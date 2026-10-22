import Foundation
import ReminderCore
import ReminderNotifications
import ReminderStorage
import UserNotifications

/// What the home screen shows about the current session.
enum SessionStatus: Equatable {
    case paused
    case active(until: Date?)
    /// Session is on, but the current moment is outside active hours.
    case waiting(nextStart: Date)
}

/// Single source of truth for the UI. Coordinates storage, planning and notifications;
/// contains no scheduling rules itself (those live in `ReminderCore`).
@MainActor
final class AppModel: ObservableObject {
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
    @Published private(set) var signing: SigningInfo?
    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined
    /// Break opened from a notification tap; presented as a timer sheet.
    @Published var activeBreak: NotificationPayload?

    let calendar: Calendar
    private let planner: ReminderPlanner
    private let settingsStore: SettingsStore
    private let historyStore: HistoryStore
    private let notifications: NotificationScheduler
    private let signingProvider: SigningInfoProvider
    private var pendingRefresh: Task<Void, Never>?

    /// Unanswered break notifications younger than this stay in Notification Center.
    private let missedGracePeriod: TimeInterval = 10 * 60

    init(
        calendar: Calendar = .current,
        settingsStore: SettingsStore = SettingsStore(),
        historyStore: HistoryStore = HistoryStore(),
        signingProvider: SigningInfoProvider = SigningInfoProvider()
    ) {
        self.calendar = calendar
        self.planner = ReminderPlanner(calendar: calendar)
        self.settingsStore = settingsStore
        self.historyStore = historyStore
        self.notifications = NotificationScheduler(calendar: calendar)
        self.signingProvider = signingProvider
        self.settings = settingsStore.loadSettings()
        self.session = settingsStore.loadSession()
        self.history = historyStore.load()
    }

    // MARK: - Lifecycle

    func bootstrap() async {
        notifications.registerCategories()
        if await notifications.authorizationStatus() == .notDetermined {
            await notifications.requestAuthorization()
        }
        await refresh()
    }

    /// Re-reads the environment and rewrites all pending notifications. Cheap and idempotent.
    func refresh() async {
        let now = Date()
        authorizationStatus = await notifications.authorizationStatus()
        await collectUnansweredBreaks(now: now)
        if let endsAt = session?.endsAt, endsAt <= now {
            setSession(nil)
        }
        signing = signingProvider.current(settings: settings.reconnect, now: now)
        plan = planner.plan(settings: settings, session: session, signing: signing, now: now)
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

    func status(at now: Date) -> SessionStatus {
        guard let session, session.isActive(at: now) else { return .paused }
        if let window = settings.activeHours.window(containing: now, calendar: calendar) {
            return .active(until: session.endsAt ?? window.end)
        }
        if let next = settings.activeHours.currentOrNextWindow(from: now, calendar: calendar) {
            return .waiting(nextStart: next.start)
        }
        return .active(until: session.endsAt)
    }

    func start() {
        setSession(Session.start(at: Date(), settings: settings, calendar: calendar))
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

    func handleNotificationResponse(_ payload: NotificationPayload, actionIdentifier: String) async {
        switch actionIdentifier {
        case NotificationIDs.Action.done:
            record(kind: payload.kind, scheduledAt: payload.scheduledAt, outcome: .done)
        case NotificationIDs.Action.skip:
            record(kind: payload.kind, scheduledAt: payload.scheduledAt, outcome: .skipped)
        case NotificationIDs.Action.start:
            start()
        case UNNotificationDefaultActionIdentifier:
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

    func sendTestNotification() async {
        await notifications.sendTest(kind: .eyeBreak, settings: settings)
    }
}
