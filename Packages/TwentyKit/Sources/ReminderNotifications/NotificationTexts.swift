import Foundation
import ReminderCore

/// User-facing notification texts (Ukrainian).
public enum NotificationTexts {
    public static func title(for kind: ReminderKind) -> String {
        switch kind {
        case .eyeBreak: return "👀 Час дати очам відпочити"
        case .walkBreak: return "🚶 Час пройтися"
        case .activation: return "☀️ Запусти 20·20·20"
        case .reconnect: return "💻 Підключи iPhone до MacBook"
        case .resumeNeeded: return "⏸ Нагадування призупинено"
        }
    }

    public static func body(for kind: ReminderKind, settings: AppSettings) -> String {
        switch kind {
        case .eyeBreak:
            return "Подивися на щось за \(settings.eyeBreak.distanceMeters) м протягом \(settings.eyeBreak.durationSeconds) с."
        case .walkBreak:
            let minutes = settings.walkBreak.durationMinutes
            return "Встань і пройдися \(minutes) \(UkrainianPlural.minutes(minutes)). Розімни спину та шию."
        case .activation:
            return "Почни робочу сесію, щоб отримувати нагадування про перерви."
        case .reconnect:
            return "Термін дії збірки скоро завершиться. Підключи iPhone до Mac і перевстанови застосунок з Xcode."
        case .resumeNeeded:
            return "Відкрий застосунок, щоб продовжити отримувати нагадування."
        }
    }

    public static let actionDone = "Зроблено"
    public static let actionSkip = "Пропустити"
    public static let actionStart = "Почати сесію"
}

public enum UkrainianPlural {
    /// Picks one of three Ukrainian plural forms: 1 хвилина, 2 хвилини, 5 хвилин.
    public static func form(_ n: Int, one: String, few: String, many: String) -> String {
        let mod10 = n % 10, mod100 = n % 100
        if mod10 == 1 && mod100 != 11 { return one }
        if (2...4).contains(mod10) && !(12...14).contains(mod100) { return few }
        return many
    }

    public static func minutes(_ n: Int) -> String { form(n, one: "хвилину", few: "хвилини", many: "хвилин") }
}
