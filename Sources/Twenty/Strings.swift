import Foundation
import TwentyCore

/// Looks up a UI text in the module's `Localizable.strings` (uk / ru / en).
func tr(_ key: String) -> String {
    NSLocalizedString(key, bundle: .module, comment: "")
}

/// `tr` with `String(format:)` arguments (`%d`, `%@`).
func tr(_ key: String, _ arguments: CVarArg...) -> String {
    String(format: tr(key), locale: Format.locale, arguments: arguments)
}

/// Plural forms stored as `<key>.one`, `<key>.few`, `<key>.many` in every language.
enum Plural {
    static func form(_ n: Int, _ key: String) -> String {
        tr("\(key).\(category(n))")
    }

    static func category(_ n: Int, languageCode: String = Format.languageCode) -> String {
        switch languageCode {
        case "uk", "ru":
            let mod10 = n % 10, mod100 = n % 100
            if mod10 == 1 && mod100 != 11 { return "one" }
            if (2...4).contains(mod10) && !(12...14).contains(mod100) { return "few" }
            return "many"
        default:
            return n == 1 ? "one" : "many"
        }
    }

    static func minutes(_ n: Int) -> String { form(n, "twenty.unit.minute") }
    static func days(_ n: Int) -> String { form(n, "twenty.unit.day") }
}

/// All UI texts. Notification texts live in `NotificationTexts`.
enum Strings {
    static var exit: String { tr("twenty.exit") }

    enum Tab {
        static var home: String { tr("twenty.tab.home") }
        static var stats: String { tr("twenty.tab.stats") }
        static var settings: String { tr("twenty.tab.settings") }
    }

    enum Home {
        static var title: String { tr("twenty.name") }
        static var statusActive: String { tr("twenty.home.statusActive") }
        static var statusPaused: String { tr("twenty.home.statusPaused") }
        static var start: String { tr("twenty.home.start") }
        static var pause: String { tr("twenty.home.pause") }
        static var untilEyeBreak: String { tr("twenty.home.untilEyeBreak") }
        static var untilWalkBreak: String { tr("twenty.home.untilWalkBreak") }
        static var pausedHint: String { tr("twenty.home.pausedHint") }
        static var noBreaksHint: String { tr("twenty.home.noBreaksHint") }
        static var nextWalk: String { tr("twenty.home.nextWalk") }
        static var today: String { tr("twenty.home.today") }
        static var none: String { "—" }
        static var notificationsOff: String { tr("twenty.home.notificationsOff") }
        static var notificationsOffHint: String { tr("twenty.home.notificationsOffHint") }
        static var openSettings: String { tr("twenty.home.openSettings") }

        static func activeSince(_ time: String) -> String { tr("twenty.home.activeSince", time) }
        static func doneOfTotal(_ total: Int) -> String { tr("twenty.home.doneOfTotal", total) }
    }

    enum Break {
        static var eyeTitle: String { tr("twenty.break.eyeTitle") }
        static var walkTitle: String { tr("twenty.break.walkTitle") }
        static var done: String { tr("twenty.action.done") }
        static var skip: String { tr("twenty.action.skip") }
        static var finished: String { tr("twenty.break.finished") }
        static func eyeHint(meters: Int) -> String { tr("twenty.break.eyeHint", meters) }
        static func walkHint(minutes: Int) -> String { tr("twenty.break.walkHint", minutes, Plural.minutes(minutes)) }
    }

    enum Stats {
        static var title: String { tr("twenty.tab.stats") }
        static var todayDone: String { tr("twenty.home.today") }
        static var streak: String { tr("twenty.stats.streak") }
        static var completion: String { tr("twenty.stats.completion") }
        static var week: String { tr("twenty.stats.week") }
        static var recent: String { tr("twenty.stats.recent") }
        static var empty: String { tr("twenty.stats.empty") }
        static var clear: String { tr("twenty.stats.clear") }
        static var clearConfirm: String { tr("twenty.stats.clearConfirm") }
        static var cancel: String { tr("twenty.cancel") }
        static var chartAxisDay: String { tr("twenty.stats.axisDay") }
        static var chartAxisCount: String { tr("twenty.stats.axisCount") }
        static var chartAxisOutcome: String { tr("twenty.stats.axisOutcome") }

        static func streakDays(_ n: Int) -> String { "\(n) \(Plural.days(n))" }

        static func outcome(_ outcome: ReminderOutcome) -> String {
            tr("twenty.outcome.\(outcome.rawValue)")
        }
    }

    enum Settings {
        static var title: String { tr("twenty.tab.settings") }

        static var eyeSection: String { tr("twenty.settings.eyeSection") }
        static var walkSection: String { tr("twenty.settings.walkSection") }
        static var enabled: String { tr("twenty.settings.enabled") }
        static var every: String { tr("twenty.settings.every") }
        static var distance: String { tr("twenty.settings.distance") }
        static var duration: String { tr("twenty.settings.duration") }

        static var activationSection: String { tr("twenty.settings.activationSection") }
        static var activationFooter: String { tr("twenty.settings.activationFooter") }
        static var time: String { tr("twenty.settings.time") }

        static var notificationsSection: String { tr("twenty.settings.notificationsSection") }
        static var permission: String { tr("twenty.settings.permission") }
        static var permissionGranted: String { tr("twenty.settings.permissionGranted") }
        static var permissionDenied: String { tr("twenty.settings.permissionDenied") }
        static var permissionUnknown: String { tr("twenty.settings.permissionUnknown") }
        static var openSystemSettings: String { tr("twenty.settings.openSystemSettings") }
        static var test: String { tr("twenty.settings.test") }
        static var testFooter: String { tr("twenty.settings.testFooter") }
        static var pending: String { tr("twenty.settings.pending") }

        static var resetSection: String { tr("twenty.settings.resetSection") }
        static var reset: String { tr("twenty.settings.reset") }
        static var resetConfirm: String { tr("twenty.settings.resetConfirm") }

        static func minutes(_ n: Int) -> String { tr("twenty.format.minutes", n) }
        static func seconds(_ n: Int) -> String { tr("twenty.format.seconds", n) }
        static func meters(_ n: Int) -> String { tr("twenty.format.meters", n) }
    }

    static func weekdayShort(_ day: Weekday) -> String {
        tr("twenty.weekday.\(day.rawValue)")
    }

    static func kindTitle(_ kind: ReminderKind) -> String {
        tr("twenty.kind.\(kind.rawValue)")
    }
}

/// Date formatting in the language the module's texts are shown in.
enum Format {
    /// Language of the loaded localization (follows the app language chosen in iOS Settings).
    static let languageCode = Bundle.module.preferredLocalizations.first ?? "uk"
    static let locale = Locale(identifier: languageCode)

    private static func formatter(_ template: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter
    }

    private static let timeFormatter = formatter("HH:mm")
    private static let dayTimeFormatter = formatter("EEEdMMMHHmm")
    private static let dayFormatter = formatter("EEEEdMMMM")

    static func time(_ date: Date) -> String { timeFormatter.string(from: date) }
    static func dayTime(_ date: Date) -> String { dayTimeFormatter.string(from: date) }
    static func day(_ date: Date) -> String { dayFormatter.string(from: date) }

    /// Time if the date is today, otherwise weekday + time.
    static func smart(_ date: Date, now: Date = Date(), calendar: Calendar = .current) -> String {
        calendar.isDate(date, inSameDayAs: now) ? time(date) : dayTime(date)
    }

    /// "mm:ss" or "h:mm:ss" countdown.
    static func countdown(_ interval: TimeInterval) -> String {
        let total = max(0, Int(interval.rounded(.up)))
        let hours = total / 3600, minutes = (total % 3600) / 60, seconds = total % 60
        return hours > 0
            ? String(format: "%d:%02d:%02d", hours, minutes, seconds)
            : String(format: "%02d:%02d", minutes, seconds)
    }
}
