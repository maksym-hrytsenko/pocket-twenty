import Foundation

public enum ReminderOutcome: String, Codable, CaseIterable, Sendable {
    case done
    case skipped
    /// Delivered, but the user did not respond before opening the app.
    case missed
}

public struct HistoryEntry: Codable, Hashable, Identifiable, Sendable {
    public var id: UUID
    public var kind: ReminderKind
    /// When the reminder was scheduled to fire. Together with `kind` identifies the reminder.
    public var scheduledAt: Date
    public var outcome: ReminderOutcome
    public var recordedAt: Date

    public init(id: UUID = UUID(), kind: ReminderKind, scheduledAt: Date, outcome: ReminderOutcome, recordedAt: Date) {
        self.id = id
        self.kind = kind
        self.scheduledAt = scheduledAt
        self.outcome = outcome
        self.recordedAt = recordedAt
    }
}

public struct DayStats: Hashable, Sendable, Identifiable {
    public var day: Date
    public var done = 0
    public var skipped = 0
    public var missed = 0

    public var id: Date { day }
    public var total: Int { done + skipped + missed }
    /// Share of completed reminders, `nil` when nothing was recorded.
    public var completionRate: Double? { total == 0 ? nil : Double(done) / Double(total) }
}

/// Aggregations over history used by the statistics screen.
public struct HistoryStats: Sendable {
    public var calendar: Calendar

    public init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    /// Stats for the last `days` days including today, oldest first.
    public func daily(_ entries: [HistoryEntry], days: Int, endingAt now: Date) -> [DayStats] {
        let today = calendar.startOfDay(for: now)
        var buckets: [Date: DayStats] = [:]
        for offset in 0..<days {
            if let day = calendar.date(byAdding: .day, value: -offset, to: today) {
                buckets[day] = DayStats(day: day)
            }
        }
        for entry in entries {
            let day = calendar.startOfDay(for: entry.scheduledAt)
            guard var stats = buckets[day] else { continue }
            switch entry.outcome {
            case .done: stats.done += 1
            case .skipped: stats.skipped += 1
            case .missed: stats.missed += 1
            }
            buckets[day] = stats
        }
        return buckets.values.sorted { $0.day < $1.day }
    }

    /// Consecutive days with at least one completed break, ending today (or yesterday if today has none yet).
    public func streak(_ entries: [HistoryEntry], now: Date) -> Int {
        let doneDays = Set(entries.filter { $0.outcome == .done }.map { calendar.startOfDay(for: $0.scheduledAt) })
        var day = calendar.startOfDay(for: now)
        if !doneDays.contains(day), let yesterday = calendar.date(byAdding: .day, value: -1, to: day) {
            day = yesterday
        }
        var count = 0
        while doneDays.contains(day) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }

    /// Totals for one day, optionally filtered by kind.
    public func summary(_ entries: [HistoryEntry], on date: Date, kind: ReminderKind? = nil) -> DayStats {
        let day = calendar.startOfDay(for: date)
        var stats = DayStats(day: day)
        for entry in entries where calendar.isDate(entry.scheduledAt, inSameDayAs: day) && (kind == nil || entry.kind == kind) {
            switch entry.outcome {
            case .done: stats.done += 1
            case .skipped: stats.skipped += 1
            case .missed: stats.missed += 1
            }
        }
        return stats
    }
}
