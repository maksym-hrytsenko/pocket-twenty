import Foundation
import ReminderCore
import UserNotifications

/// Identifiers shared between the scheduler and the app's notification delegate.
public enum NotificationIDs {
    public enum Category {
        public static let breakReminder = "BREAK"
        public static let activation = "ACTIVATION"
        public static let info = "INFO"
    }

    public enum Action {
        public static let done = "DONE"
        public static let skip = "SKIP"
        public static let start = "START"
    }

    enum UserInfo {
        static let kind = "kind"
        static let scheduledAt = "scheduledAt"
    }
}

/// Reminder identity decoded from a delivered notification.
public struct NotificationPayload: Hashable, Sendable, Identifiable {
    public var kind: ReminderKind
    public var scheduledAt: Date
    public var requestIdentifier: String

    public var id: String { requestIdentifier }
}

/// Adapter over `UNUserNotificationCenter`: registers categories and mirrors a plan into pending requests.
public final class NotificationScheduler {
    private let center: UNUserNotificationCenter
    private let calendar: Calendar

    public init(center: UNUserNotificationCenter = .current(), calendar: Calendar = .current) {
        self.center = center
        self.calendar = calendar
    }

    public func registerCategories() {
        let done = UNNotificationAction(identifier: NotificationIDs.Action.done, title: NotificationTexts.actionDone, options: [])
        let skip = UNNotificationAction(identifier: NotificationIDs.Action.skip, title: NotificationTexts.actionSkip, options: [])
        let start = UNNotificationAction(identifier: NotificationIDs.Action.start, title: NotificationTexts.actionStart, options: [.foreground])
        center.setNotificationCategories([
            UNNotificationCategory(identifier: NotificationIDs.Category.breakReminder, actions: [done, skip], intentIdentifiers: []),
            UNNotificationCategory(identifier: NotificationIDs.Category.activation, actions: [start], intentIdentifiers: []),
            UNNotificationCategory(identifier: NotificationIDs.Category.info, actions: [], intentIdentifiers: []),
        ])
    }

    @discardableResult
    public func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    public func authorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    /// Replaces all pending requests with the given plan.
    public func apply(_ plan: [PlannedReminder], settings: AppSettings) async {
        center.removeAllPendingNotificationRequests()
        for reminder in plan.prefix(ReminderPlanner.systemPendingLimit) {
            let components = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: reminder.fireDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(identifier: reminder.id, content: content(for: reminder, settings: settings), trigger: trigger)
            try? await center.add(request)
        }
    }

    /// Sends a sample notification in a few seconds, to check that delivery works.
    public func sendTest(kind: ReminderKind, settings: AppSettings, delay: TimeInterval = 5) async {
        let reminder = PlannedReminder(kind: kind, fireDate: Date().addingTimeInterval(delay))
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
        let request = UNNotificationRequest(identifier: "test-\(reminder.id)", content: content(for: reminder, settings: settings), trigger: trigger)
        try? await center.add(request)
    }

    /// Break notifications that are still shown in Notification Center.
    public func deliveredBreaks() async -> [NotificationPayload] {
        await center.deliveredNotifications()
            .compactMap { Self.payload(from: $0.request) }
            .filter { $0.kind.isBreak }
    }

    public func removeDelivered(identifiers: [String]) {
        center.removeDeliveredNotifications(withIdentifiers: identifiers)
    }

    public static func payload(from request: UNNotificationRequest) -> NotificationPayload? {
        let info = request.content.userInfo
        guard let rawKind = info[NotificationIDs.UserInfo.kind] as? String,
              let kind = ReminderKind(rawValue: rawKind),
              let timestamp = info[NotificationIDs.UserInfo.scheduledAt] as? TimeInterval else { return nil }
        return NotificationPayload(kind: kind, scheduledAt: Date(timeIntervalSince1970: timestamp), requestIdentifier: request.identifier)
    }

    private func content(for reminder: PlannedReminder, settings: AppSettings) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = NotificationTexts.title(for: reminder.kind)
        content.body = NotificationTexts.body(for: reminder.kind, settings: settings)
        content.sound = .default
        content.threadIdentifier = reminder.kind.rawValue
        content.userInfo = [
            NotificationIDs.UserInfo.kind: reminder.kind.rawValue,
            NotificationIDs.UserInfo.scheduledAt: reminder.fireDate.timeIntervalSince1970,
        ]
        switch reminder.kind {
        case .eyeBreak, .walkBreak: content.categoryIdentifier = NotificationIDs.Category.breakReminder
        case .activation: content.categoryIdentifier = NotificationIDs.Category.activation
        case .reconnect, .resumeNeeded: content.categoryIdentifier = NotificationIDs.Category.info
        }
        return content
    }
}
