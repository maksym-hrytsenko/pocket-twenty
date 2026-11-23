import Foundation
import PocketKit
import TwentyCore
import UserNotifications

/// Identifiers of the module's notification categories, actions and payload keys.
/// The hub's notifier prefixes them with the module id.
enum NotificationIDs {
    enum Category {
        static let breakReminder = "break"
        static let activation = "activation"
    }

    enum Action {
        static let done = "done"
        static let skip = "skip"
        static let start = "start"
    }

    enum UserInfo {
        static let kind = "kind"
        static let scheduledAt = "scheduledAt"
    }
}

/// Reminder identity decoded from a delivered notification.
struct NotificationPayload: Hashable, Sendable, Identifiable {
    var kind: ReminderKind
    var scheduledAt: Date
    /// Module-local notification id.
    var requestIdentifier: String

    var id: String { requestIdentifier }

    init(kind: ReminderKind, scheduledAt: Date, requestIdentifier: String) {
        self.kind = kind
        self.scheduledAt = scheduledAt
        self.requestIdentifier = requestIdentifier
    }

    /// Decodes the string payload the hub delivers (and `ModuleNotifier.delivered()` returns).
    init?(userInfo: [String: String], requestIdentifier: String = "") {
        guard let rawKind = userInfo[NotificationIDs.UserInfo.kind],
              let kind = ReminderKind(rawValue: rawKind),
              let rawDate = userInfo[NotificationIDs.UserInfo.scheduledAt],
              let timestamp = TimeInterval(rawDate) else { return nil }
        let id = requestIdentifier.isEmpty ? PlannedReminder(kind: kind, fireDate: Date(timeIntervalSince1970: timestamp)).id : requestIdentifier
        self.init(kind: kind, scheduledAt: Date(timeIntervalSince1970: timestamp), requestIdentifier: id)
    }

    static func userInfo(for reminder: PlannedReminder) -> [String: String] {
        [
            NotificationIDs.UserInfo.kind: reminder.kind.rawValue,
            NotificationIDs.UserInfo.scheduledAt: String(Int(reminder.fireDate.timeIntervalSince1970)),
        ]
    }
}

/// Mirrors a plan into this module's pending notifications through the hub's `ModuleNotifier`,
/// so other modules' notifications are never touched.
@MainActor
final class NotificationScheduler {
    private let notifier: ModuleNotifier
    private let calendar: Calendar

    init(notifier: ModuleNotifier, calendar: Calendar = .current) {
        self.notifier = notifier
        self.calendar = calendar
    }

    func registerCategories() async {
        await notifier.setCategories([
            NotificationCategory(id: NotificationIDs.Category.breakReminder, actions: [
                NotificationAction(id: NotificationIDs.Action.done, title: NotificationTexts.actionDone),
                NotificationAction(id: NotificationIDs.Action.skip, title: NotificationTexts.actionSkip),
            ]),
            NotificationCategory(id: NotificationIDs.Category.activation, actions: [
                NotificationAction(id: NotificationIDs.Action.start, title: NotificationTexts.actionStart, opensApp: true),
            ]),
        ])
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        await notifier.requestAuthorization()
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        await notifier.authorizationStatus()
    }

    /// Replaces this module's pending requests with the given plan.
    func apply(_ plan: [PlannedReminder], settings: AppSettings) async {
        notifier.cancel(ids: await notifier.pendingIDs())
        for reminder in plan {
            let components = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: reminder.fireDate)
            try? await notifier.schedule(
                id: reminder.id,
                title: NotificationTexts.title(for: reminder.kind),
                body: NotificationTexts.body(for: reminder.kind, settings: settings),
                trigger: .calendar(components, repeats: false),
                route: TwentyRoute.route(for: reminder.kind),
                userInfo: NotificationPayload.userInfo(for: reminder),
                category: Self.category(for: reminder.kind)
            )
        }
    }

    /// Sends a sample notification in a few seconds, to check that delivery works.
    func sendTest(kind: ReminderKind, settings: AppSettings, delay: TimeInterval = 5) async {
        let reminder = PlannedReminder(kind: kind, fireDate: Date().addingTimeInterval(delay))
        try? await notifier.schedule(
            id: "test-\(reminder.id)",
            title: NotificationTexts.title(for: kind),
            body: NotificationTexts.body(for: kind, settings: settings),
            trigger: .after(delay),
            route: TwentyRoute.route(for: kind),
            userInfo: NotificationPayload.userInfo(for: reminder),
            category: Self.category(for: kind)
        )
    }

    /// Break notifications of this module still shown in Notification Center.
    func deliveredBreaks() async -> [NotificationPayload] {
        await notifier.delivered()
            .compactMap { NotificationPayload(userInfo: $0.userInfo, requestIdentifier: $0.id) }
            .filter { $0.kind.isBreak }
    }

    func removeDelivered(identifiers: [String]) {
        notifier.removeDelivered(ids: identifiers)
    }

    static func category(for kind: ReminderKind) -> String? {
        switch kind {
        case .eyeBreak, .walkBreak: return NotificationIDs.Category.breakReminder
        case .activation: return NotificationIDs.Category.activation
        case .reconnect, .resumeNeeded: return nil
        }
    }
}
