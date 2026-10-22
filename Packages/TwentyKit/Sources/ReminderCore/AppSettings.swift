import Foundation

// All settings types decode missing keys with defaults, so adding a field never wipes stored user settings.

/// 20-20-20 rule: every `intervalMinutes`, look `distanceMeters` away for `durationSeconds`.
public struct EyeBreakSettings: Codable, Hashable, Sendable {
    public var isEnabled = true
    public var intervalMinutes = 20
    public var distanceMeters = 20
    public var durationSeconds = 20

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = EyeBreakSettings()
        isEnabled = try c.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? d.isEnabled
        intervalMinutes = try c.decodeIfPresent(Int.self, forKey: .intervalMinutes) ?? d.intervalMinutes
        distanceMeters = try c.decodeIfPresent(Int.self, forKey: .distanceMeters) ?? d.distanceMeters
        durationSeconds = try c.decodeIfPresent(Int.self, forKey: .durationSeconds) ?? d.durationSeconds
    }
}

/// Stand up and walk for `durationMinutes` every `intervalMinutes`.
public struct WalkBreakSettings: Codable, Hashable, Sendable {
    public var isEnabled = true
    public var intervalMinutes = 120
    public var durationMinutes = 2

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = WalkBreakSettings()
        isEnabled = try c.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? d.isEnabled
        intervalMinutes = try c.decodeIfPresent(Int.self, forKey: .intervalMinutes) ?? d.intervalMinutes
        durationMinutes = try c.decodeIfPresent(Int.self, forKey: .durationMinutes) ?? d.durationMinutes
    }
}

/// Reminder to start a work session ("launch the app") on selected days.
public struct ActivationReminderSettings: Codable, Hashable, Sendable {
    public var isEnabled = true
    public var weekdays: Set<Weekday> = Weekday.workdays
    public var time = TimeOfDay(hour: 9, minute: 0)

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = ActivationReminderSettings()
        isEnabled = try c.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? d.isEnabled
        weekdays = try c.decodeIfPresent(Set<Weekday>.self, forKey: .weekdays) ?? d.weekdays
        time = try c.decodeIfPresent(TimeOfDay.self, forKey: .time) ?? d.time
    }
}

/// Reminder to reconnect the device to the Mac and reinstall the build before its signature expires.
public struct ReconnectReminderSettings: Codable, Hashable, Sendable {
    public var isEnabled = true
    /// How many days before expiry the main reminder fires.
    public var leadDays = 1
    public var time = TimeOfDay(hour: 10, minute: 0)
    /// Signature lifetime used when the real expiry date cannot be read (free Apple ID = 7 days).
    public var fallbackPeriodDays = 7

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = ReconnectReminderSettings()
        isEnabled = try c.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? d.isEnabled
        leadDays = try c.decodeIfPresent(Int.self, forKey: .leadDays) ?? d.leadDays
        time = try c.decodeIfPresent(TimeOfDay.self, forKey: .time) ?? d.time
        fallbackPeriodDays = try c.decodeIfPresent(Int.self, forKey: .fallbackPeriodDays) ?? d.fallbackPeriodDays
    }
}

public struct AppSettings: Codable, Hashable, Sendable {
    public var eyeBreak = EyeBreakSettings()
    public var walkBreak = WalkBreakSettings()
    /// Days and hours when break reminders may fire.
    public var activeHours = WeeklySchedule(weekdays: Weekday.workdays, start: TimeOfDay(hour: 9), end: TimeOfDay(hour: 18))
    public var activation = ActivationReminderSettings()
    public var reconnect = ReconnectReminderSettings()
    /// When true, a started session stops automatically at the end of the current active window.
    public var autoPauseAfterActiveHours = true

    public static let `default` = AppSettings()

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = AppSettings()
        eyeBreak = try c.decodeIfPresent(EyeBreakSettings.self, forKey: .eyeBreak) ?? d.eyeBreak
        walkBreak = try c.decodeIfPresent(WalkBreakSettings.self, forKey: .walkBreak) ?? d.walkBreak
        activeHours = try c.decodeIfPresent(WeeklySchedule.self, forKey: .activeHours) ?? d.activeHours
        activation = try c.decodeIfPresent(ActivationReminderSettings.self, forKey: .activation) ?? d.activation
        reconnect = try c.decodeIfPresent(ReconnectReminderSettings.self, forKey: .reconnect) ?? d.reconnect
        autoPauseAfterActiveHours = try c.decodeIfPresent(Bool.self, forKey: .autoPauseAfterActiveHours) ?? d.autoPauseAfterActiveHours
    }
}

/// Allowed ranges for numeric settings, shared by UI and validation.
public enum SettingsLimits {
    public static let eyeIntervalMinutes = 5...120
    public static let eyeDistanceMeters = 5...100
    public static let eyeDurationSeconds = 10...120
    public static let walkIntervalMinutes = 30...240
    public static let walkDurationMinutes = 1...15
    public static let reconnectLeadDays = 0...3
    public static let reconnectFallbackDays = 1...365
}
