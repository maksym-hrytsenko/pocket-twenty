import Foundation
import PocketKit
import TwentyCore
import TwentyStorage
import UserNotifications

/// Single source of truth for the UI. Coordinates storage, planning and notifications;
/// contains no scheduling rules itself (those live in `TwentyCore`).
@MainActor
final class TwentyModel: ObservableObject {
    /// Pending-notification budget of this module. iOS allows 64 per app and the hub
    /// shares them between all modules, so 20·20·20 keeps a smaller rolling window.
    static let notificationBudget = 40

    @Published var settings: AppSettings {
        didSet {
            guard settings != oldValue else { return }
            settingsStore.saveSettings(settings)
            scheduleRefresh()
        }
    }
    @Published private(set) var session: Session?
    @Published private(set) var history: [HistoryEntry]
    @Published private(set) var plan: [PlannedReminder] = []
    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined
    /// Break opened from a notification tap; presented as a timer sheet.
    @Published var activeBreak: NotificationPayload?
    /// Selected tab of the root screen; deep links switch it.
    @Published var selectedTab: TwentyTab = .home

    let calendar: Calendar
    private let planner: ReminderPlanner
    private let settingsStore: SettingsStore
    private let historyStore: HistoryStore
    private let notifications: NotificationScheduler
    private var pendingRefresh: Task<Void, Never>?

    /// Unanswered break notifications younger than this stay in Notification Center.
    private let missedGracePeriod: TimeInterval = 10 * 60

    init(context: ModuleContext, calendar: Calendar = .current) {
        self.calendar = calendar
        self.planner = ReminderPlanner(calendar: calendar, budget: Self.notificationBudget)
        self.settingsStore = SettingsStore(defaults: context.defaults)
        self.historyStore = HistoryStore(fileURL: context.storageDirectory.appendingPathComponent("history.json"))
        self.notifications = NotificationScheduler(notifier: context.notifier, calendar: calendar)
        self.settings = settingsStore.loadSettings()
        self.session = settingsStore.loadSession()
        self.history = historyStore.load()
    }

    // MARK: - Lifecycle

    /// Called once per app launch (also in the background): categories and a fresh plan.
    func launch() async {
        await notifications.registerCategories()
        await refresh()
    }

    /// Asks for notification permission the first time the module is opened.
    func requestAuthorizationIfNeeded() async {
        if await notifications.authorizationStatus() == .notDetermined {
            await notifications.requestAuthorization()
        }
        await refresh()
    }

    /// Re-reads the environment and rewrites this module's pending notifications. Cheap and idempotent.
    func refresh() async {
        let now = Date()
        authorizationStatus = await notifications.authorizationStatus()
        await collectUnansweredBreaks(now: now)
        // The hub reminds about re-signing itself, so no reconnect reminders here.
        plan = planner.plan(settings: settings, session: session, signing: nil, now: now)
        await notifications.apply(plan, settings: settings)
    }

    private func scheduleRefresh() {
        pendingRefresh?.cancel()
        pendingRefresh = Task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            await refresh()
        }
    }

    // MARK: - Session

    var isRunning: Bool { session != nil }

    func start() {
        setSession(Session(startedAt: Date()))
        Task { await refresh() }
    }

    func pause() {
        setSession(nil)
        Task { await refresh() }
    }

    private func setSession(_ newValue: Session?) {
        session = newValue
        settingsStore.saveSession(newValue)
    }

    // MARK: - Plan queries

    func nextReminder(of kinds: Set<ReminderKind>, after now: Date) -> PlannedReminder? {
        plan.first { kinds.contains($0.kind) && $0.fireDate > now }
    }

    func interval(of kind: ReminderKind) -> TimeInterval {
        switch kind {
        case .walkBreak: return TimeInterval(settings.walkBreak.intervalMinutes * 60)
        default: return TimeInterval(settings.eyeBreak.intervalMinutes * 60)
        }
    }

    // MARK: - History

    func record(kind: ReminderKind, scheduledAt: Date, outcome: ReminderOutcome) {
        history = historyStore.record([HistoryEntry(kind: kind, scheduledAt: scheduledAt, outcome: outcome, recordedAt: Date())])
    }

    func clearHistory() {
        historyStore.clear()
        history = []
    }

    /// Delivered break notifications the user never answered are logged as missed.
    private func collectUnansweredBreaks(now: Date) async {
        let stale = await notifications.deliveredBreaks().filter { now.timeIntervalSince($0.scheduledAt) > missedGracePeriod }
        guard !stale.isEmpty else { return }
        let answered = Set(history.map { PlannedReminder(kind: $0.kind, fireDate: $0.scheduledAt).id })
        let missed = stale
            .filter { !answered.contains(PlannedReminder(kind: $0.kind, fireDate: $0.scheduledAt).id) }
            .map { HistoryEntry(kind: $0.kind, scheduledAt: $0.scheduledAt, outcome: .missed, recordedAt: now) }
        if !missed.isEmpty {
            history = historyStore.record(missed, now: now)
        }
        notifications.removeDelivered(identifiers: stale.map(\.requestIdentifier))
    }

    // MARK: - Notifications

    /// Handles a tap or an action button on one of this module's notifications (delivered by the hub).
    func handleNotificationResponse(_ userInfo: [String: String]) async {
        guard let payload = NotificationPayload(userInfo: userInfo) else { return }
        switch userInfo[ModuleNotifier.actionKey] {
        case NotificationIDs.Action.done:
            record(kind: payload.kind, scheduledAt: payload.scheduledAt, outcome: .done)
        case NotificationIDs.Action.skip:
            record(kind: payload.kind, scheduledAt: payload.scheduledAt, outcome: .skipped)
        case NotificationIDs.Action.start:
            start()
        case nil:
            if payload.kind == .activation {
                start()
            } else if payload.kind.isBreak {
                activeBreak = payload
            }
        default:
            break
        }
        // Every response gives the app a moment of runtime: use it to top up the notification buffer.
        await refresh()
    }

    /// Shows the screen a deep link names (see `TwentyRoute`).
    func open(route: String) {
        selectedTab = TwentyRoute.tab(for: route)
    }

    func sendTestNotification() async {
        await notifications.sendTest(kind: .eyeBreak, settings: settings)
    }
}
