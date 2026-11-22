import Foundation

/// Pure scheduling logic: given settings, session and signing info, computes the notifications to deliver.
///
/// iOS keeps at most 64 pending local notifications per app, so the planner works with a rolling
/// window limited by `budget`. Fixed reminders (activation, reconnect) are planned first; the rest of
/// the budget goes to break reminders. If breaks do not fit, a `.resumeNeeded` reminder is placed at
/// the first dropped slot, asking the user to open the app so the buffer can be refilled.
public struct ReminderPlanner: Sendable {
    public static let systemPendingLimit = 64

    public var calendar: Calendar
    public var budget: Int
    public var horizonDays: Int

    public init(calendar: Calendar = .current, budget: Int = 60, horizonDays: Int = 14) {
        self.calendar = calendar
        self.budget = min(budget, Self.systemPendingLimit)
        self.horizonDays = horizonDays
    }

    public func plan(settings: AppSettings, session: Session?, signing: SigningInfo?, now: Date) -> [PlannedReminder] {
        var fixed = reconnectReminders(settings: settings.reconnect, signing: signing, now: now)
            + activationReminders(settings: settings.activation, session: session, now: now)
        fixed.sort { $0.fireDate < $1.fireDate }
        fixed = Array(fixed.prefix(max(0, budget - 1)))

        let breakBudget = max(0, budget - fixed.count - 1)
        var breaks = breakReminders(settings: settings, session: session, now: now, limit: breakBudget + 1)
        var result = fixed
        if breaks.count > breakBudget {
            result.append(PlannedReminder(kind: .resumeNeeded, fireDate: breaks[breakBudget].fireDate))
            breaks = Array(breaks.prefix(breakBudget))
        }
        result += breaks
        return result.sorted { $0.fireDate < $1.fireDate }
    }

    // MARK: - Breaks

    /// Eye and walk breaks counted from session start while the session is active. Returns at most `limit` items.
    func breakReminders(settings: AppSettings, session: Session?, now: Date, limit: Int) -> [PlannedReminder] {
        guard let session, limit > 0 else { return [] }

        let eyeInterval = settings.eyeBreak.isEnabled ? TimeInterval(max(1, settings.eyeBreak.intervalMinutes) * 60) : nil
        let walkInterval = settings.walkBreak.isEnabled ? TimeInterval(max(1, settings.walkBreak.intervalMinutes) * 60) : nil
        guard eyeInterval != nil || walkInterval != nil else { return [] }
        guard let horizonEnd = calendar.date(byAdding: .day, value: horizonDays, to: now) else { return [] }

        let anchor = session.startedAt
        var nextEye = eyeInterval.map { firstOccurrence(anchor: anchor, interval: $0, after: now) }
        var nextWalk = walkInterval.map { firstOccurrence(anchor: anchor, interval: $0, after: now) }

        // Merge both series in time order.
        var result: [PlannedReminder] = []
        while result.count < limit {
            let candidates = [nextEye, nextWalk].compactMap { $0 }
            guard let date = candidates.min(), date < horizonEnd else { break }

            if let walk = nextWalk, let walkInterval, walk == date {
                result.append(PlannedReminder(kind: .walkBreak, fireDate: walk))
                nextWalk = walk.addingTimeInterval(walkInterval)
                // A walk break also rests the eyes, so it replaces an eye break at the same moment.
                if let eye = nextEye, let eyeInterval, abs(eye.timeIntervalSince(walk)) < 60 {
                    nextEye = eye.addingTimeInterval(eyeInterval)
                }
            } else if let eye = nextEye, let eyeInterval {
                result.append(PlannedReminder(kind: .eyeBreak, fireDate: eye))
                nextEye = eye.addingTimeInterval(eyeInterval)
            }
        }
        return result
    }

    /// The first `anchor + k * interval` (k >= 1) strictly after `now`.
    func firstOccurrence(anchor: Date, interval: TimeInterval, after now: Date) -> Date {
        var step = 1.0
        if anchor < now {
            step = max(1, (now.timeIntervalSince(anchor) / interval).rounded(.up))
        }
        var date = anchor.addingTimeInterval(step * interval)
        if date <= now { date.addTimeInterval(interval) }
        return date
    }

    // MARK: - Activation

    /// One reminder per selected day within the horizon, skipped when a session is already active at that time.
    func activationReminders(settings: ActivationReminderSettings, session: Session?, now: Date) -> [PlannedReminder] {
        guard settings.isEnabled, !settings.weekdays.isEmpty else { return [] }
        let today = calendar.startOfDay(for: now)
        var result: [PlannedReminder] = []
        for offset in 0..<horizonDays {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  settings.weekdays.contains(Weekday(of: day, calendar: calendar)) else { continue }
            let fireDate = settings.time.date(on: day, calendar: calendar)
            guard fireDate > now else { continue }
            if let session, session.isActive(at: fireDate) { continue }
            result.append(PlannedReminder(kind: .activation, fireDate: fireDate))
        }
        return result
    }

    // MARK: - Reconnect

    /// Hours before expiry when the final "last chance" reminder fires.
    static let lastCallHours = 3

    /// Main reminder `leadDays` before expiry at the configured time, plus a last call a few hours before expiry.
    func reconnectReminders(settings: ReconnectReminderSettings, signing: SigningInfo?, now: Date) -> [PlannedReminder] {
        guard settings.isEnabled, let signing, signing.expiresAt > now else { return [] }
        var dates: [Date] = []
        let expiryDay = calendar.startOfDay(for: signing.expiresAt)
        if let leadDay = calendar.date(byAdding: .day, value: -max(0, settings.leadDays), to: expiryDay) {
            dates.append(settings.time.date(on: leadDay, calendar: calendar))
        }
        dates.append(signing.expiresAt.addingTimeInterval(TimeInterval(-Self.lastCallHours * 3600)))

        return Set(dates)
            .filter { $0 > now && $0 < signing.expiresAt }
            .sorted()
            .map { PlannedReminder(kind: .reconnect, fireDate: $0) }
    }
}
