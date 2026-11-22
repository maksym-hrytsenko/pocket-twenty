import Foundation
import TwentyCore

/// Notification texts, localized like the rest of the UI.
enum NotificationTexts {
    static func title(for kind: ReminderKind) -> String {
        tr("twenty.notification.\(kind.rawValue).title")
    }

    static func body(for kind: ReminderKind, settings: AppSettings) -> String {
        switch kind {
        case .eyeBreak:
            return tr("twenty.notification.eyeBreak.body", settings.eyeBreak.distanceMeters, settings.eyeBreak.durationSeconds)
        case .walkBreak:
            let minutes = settings.walkBreak.durationMinutes
            return tr("twenty.notification.walkBreak.body", minutes, Plural.minutes(minutes))
        case .activation, .reconnect, .resumeNeeded:
            return tr("twenty.notification.\(kind.rawValue).body")
        }
    }

    static var actionDone: String { tr("twenty.action.done") }
    static var actionSkip: String { tr("twenty.action.skip") }
    static var actionStart: String { tr("twenty.action.start") }
}
