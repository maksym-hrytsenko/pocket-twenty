import Foundation

public enum ReminderKind: String, Codable, CaseIterable, Sendable {
    /// Look into the distance (20-20-20 rule).
    case eyeBreak
    /// Stand up and walk.
    case walkBreak
    /// Start the work session.
    case activation
    /// Reconnect the device to the Mac before the build expires.
    case reconnect
    /// The planned notification buffer ran out; open the app to continue.
    case resumeNeeded

    /// Break reminders are the ones tracked in history.
    public var isBreak: Bool { self == .eyeBreak || self == .walkBreak }
}

/// A single notification the system should deliver.
public struct PlannedReminder: Hashable, Sendable, Identifiable {
    public var kind: ReminderKind
    public var fireDate: Date

    public init(kind: ReminderKind, fireDate: Date) {
        self.kind = kind
        self.fireDate = fireDate
    }

    /// Stable identifier, also used as the notification request identifier.
    public var id: String { "\(kind.rawValue)-\(Int(fireDate.timeIntervalSince1970))" }
}

/// A running work session. Break reminders are planned only while a session is active.
public struct Session: Codable, Hashable, Sendable {
    public var startedAt: Date
    /// `nil` means the session runs until paused manually.
    public var endsAt: Date?

    public init(startedAt: Date, endsAt: Date?) {
        self.startedAt = startedAt
        self.endsAt = endsAt
    }

    public func isActive(at date: Date) -> Bool {
        date >= startedAt && (endsAt.map { date < $0 } ?? true)
    }

    /// Creates a session starting at `now`. With auto-pause it ends with the current (or next) active window.
    public static func start(at now: Date, settings: AppSettings, calendar: Calendar) -> Session {
        guard settings.autoPauseAfterActiveHours,
              let window = settings.activeHours.currentOrNextWindow(from: now, calendar: calendar) else {
            return Session(startedAt: now, endsAt: nil)
        }
        return Session(startedAt: now, endsAt: window.end)
    }
}

/// When the installed build stops launching and how that date was obtained.
public struct SigningInfo: Hashable, Sendable {
    public enum Source: String, Sendable {
        /// Read from `embedded.mobileprovision`.
        case provisioningProfile
        /// Install date + `ReconnectReminderSettings.fallbackPeriodDays`.
        case estimated
    }

    public var expiresAt: Date
    public var source: Source

    public init(expiresAt: Date, source: Source) {
        self.expiresAt = expiresAt
        self.source = source
    }
}

public enum ProvisioningProfile {
    /// Extracts `ExpirationDate` from an `embedded.mobileprovision` file (a CMS envelope around an XML plist).
    public static func expirationDate(from data: Data) -> Date? {
        guard let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex) else {
            return nil
        }
        let plistData = data.subdata(in: start.lowerBound..<end.upperBound)
        let plist = try? PropertyListSerialization.propertyList(from: plistData, format: nil) as? [String: Any]
        return plist?["ExpirationDate"] as? Date
    }
}
