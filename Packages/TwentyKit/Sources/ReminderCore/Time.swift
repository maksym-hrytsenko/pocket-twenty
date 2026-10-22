import Foundation

/// Day of week using `Calendar` numbering (1 = Sunday ... 7 = Saturday).
public enum Weekday: Int, Codable, CaseIterable, Comparable, Sendable {
    case sunday = 1, monday, tuesday, wednesday, thursday, friday, saturday

    /// Monday-first order used by the UI.
    public static let mondayFirst: [Weekday] = [.monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday]
    public static let workdays: Set<Weekday> = [.monday, .tuesday, .wednesday, .thursday, .friday]

    public init(of date: Date, calendar: Calendar) {
        self = Weekday(rawValue: calendar.component(.weekday, from: date)) ?? .monday
    }

    public static func < (lhs: Weekday, rhs: Weekday) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// Wall-clock time without a date.
public struct TimeOfDay: Codable, Hashable, Comparable, Sendable {
    public var hour: Int
    public var minute: Int

    public init(hour: Int, minute: Int = 0) {
        self.hour = min(max(hour, 0), 23)
        self.minute = min(max(minute, 0), 59)
    }

    public init(date: Date, calendar: Calendar) {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        self.init(hour: parts.hour ?? 0, minute: parts.minute ?? 0)
    }

    public var minutesSinceMidnight: Int { hour * 60 + minute }

    /// The moment this time occurs on the given day.
    public func date(on day: Date, calendar: Calendar) -> Date {
        if let date = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) {
            return date
        }
        // DST gap: fall back to a plain offset from midnight.
        return calendar.startOfDay(for: day).addingTimeInterval(TimeInterval(minutesSinceMidnight * 60))
    }

    public static func < (lhs: TimeOfDay, rhs: TimeOfDay) -> Bool {
        lhs.minutesSinceMidnight < rhs.minutesSinceMidnight
    }
}

/// Recurring daily time range limited to selected weekdays (e.g. workdays 09:00–18:00).
/// Ranges crossing midnight are not supported: `end` must be later than `start`.
public struct WeeklySchedule: Codable, Hashable, Sendable {
    public var weekdays: Set<Weekday>
    public var start: TimeOfDay
    public var end: TimeOfDay

    public init(weekdays: Set<Weekday>, start: TimeOfDay, end: TimeOfDay) {
        self.weekdays = weekdays
        self.start = start
        self.end = end
    }

    public var isValid: Bool { !weekdays.isEmpty && end > start }

    /// Active window on the given calendar day, if that day is active.
    public func window(on day: Date, calendar: Calendar) -> DateInterval? {
        guard isValid, weekdays.contains(Weekday(of: day, calendar: calendar)) else { return nil }
        let startDate = start.date(on: day, calendar: calendar)
        let endDate = end.date(on: day, calendar: calendar)
        guard endDate > startDate else { return nil }
        return DateInterval(start: startDate, end: endDate)
    }

    /// All active windows intersecting `[from, to)`, in chronological order.
    public func windows(from: Date, to: Date, calendar: Calendar) -> [DateInterval] {
        guard isValid, to > from else { return [] }
        var result: [DateInterval] = []
        var day = calendar.startOfDay(for: from)
        while day < to {
            if let window = window(on: day, calendar: calendar), window.end > from, window.start < to {
                result.append(window)
            }
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return result
    }

    /// Window that contains `date` (start inclusive, end exclusive).
    public func window(containing date: Date, calendar: Calendar) -> DateInterval? {
        guard let window = window(on: date, calendar: calendar),
              window.start <= date, date < window.end else { return nil }
        return window
    }

    /// The window containing `date`, or the next one after it.
    public func currentOrNextWindow(from date: Date, calendar: Calendar, searchDays: Int = 8) -> DateInterval? {
        guard let limit = calendar.date(byAdding: .day, value: searchDays, to: date) else { return nil }
        return windows(from: date, to: limit, calendar: calendar).first
    }
}
