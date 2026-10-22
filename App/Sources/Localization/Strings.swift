import Foundation
import ReminderCore
import ReminderNotifications

/// All user-facing UI texts (Ukrainian). Notification texts live in `NotificationTexts`.
enum Strings {
    enum Tab {
        static let home = "Головна"
        static let stats = "Статистика"
        static let settings = "Налаштування"
    }

    enum Home {
        static let title = "20·20·20"
        static let statusActive = "Активно"
        static let statusPaused = "На паузі"
        static let statusWaiting = "Очікує робочого часу"
        static let start = "Почати"
        static let pause = "Пауза"
        static let untilEyeBreak = "до перерви для очей"
        static let untilWalkBreak = "до прогулянки"
        static let pausedHint = "Натисни «Почати», щоб отримувати нагадування"
        static let noBreaksHint = "Усі нагадування про перерви вимкнено"
        static let nextWalk = "Прогулянка"
        static let today = "Сьогодні"
        static let doneLabel = "виконано"
        static let none = "—"
        static let notificationsOff = "Сповіщення вимкнено"
        static let notificationsOffHint = "Без дозволу на сповіщення нагадування не прийдуть."
        static let openSettings = "Відкрити налаштування"
        static let buildValidUntil = "Збірка дійсна до"
        static let estimated = "орієнтовно"
        static let reconnectSoon = "Підключи iPhone до MacBook і перевстанови застосунок з Xcode."

        static func activeUntil(_ time: String) -> String { "до \(time)" }
        static func startsAt(_ dayTime: String) -> String { "Старт: \(dayTime)" }
        static func daysLeft(_ days: Int) -> String {
            days <= 0 ? "сьогодні" : "ще \(days) \(UkrainianPlural.form(days, one: "день", few: "дні", many: "днів"))"
        }
    }

    enum Break {
        static let eyeTitle = "Подивися вдалину"
        static let walkTitle = "Пройдися"
        static let done = "Зроблено"
        static let skip = "Пропустити"
        static let finished = "Готово! Можна повертатися до роботи"
        static func eyeHint(meters: Int) -> String { "Знайди предмет на відстані \(meters) м і дивися на нього" }
        static func walkHint(minutes: Int) -> String { "Встань і походи \(minutes) \(UkrainianPlural.minutes(minutes))" }
    }

    enum Stats {
        static let title = "Статистика"
        static let todayDone = "Сьогодні"
        static let streak = "Серія"
        static let completion = "За 7 днів"
        static let week = "Останні 7 днів"
        static let recent = "Історія"
        static let empty = "Тут з'явиться історія перерв. Відповідай на сповіщення «Зроблено» або «Пропустити»."
        static let clear = "Очистити історію"
        static let clearConfirm = "Видалити всю історію?"
        static let cancel = "Скасувати"
        static let days = "дн."
        static let chartAxisDay = "День"
        static let chartAxisCount = "Кількість"
        static let chartAxisOutcome = "Результат"

        static func outcome(_ outcome: ReminderOutcome) -> String {
            switch outcome {
            case .done: return "Виконано"
            case .skipped: return "Пропущено"
            case .missed: return "Без відповіді"
            }
        }
    }

    enum Settings {
        static let title = "Налаштування"

        static let sessionSection = "Сесія"
        static let autoPause = "Пауза після робочого часу"
        static let autoPauseFooter = "Сесія автоматично зупиняється в кінці активних годин. Наступного дня прийде нагадування про запуск."

        static let activeHoursSection = "Активні години"
        static let activeHoursFooter = "Нагадування про перерви приходять лише в обрані дні та години."
        static let from = "Початок"
        static let to = "Кінець"

        static let eyeSection = "Перерва для очей (20·20·20)"
        static let walkSection = "Прогулянка"
        static let enabled = "Увімкнено"
        static let every = "Кожні"
        static let distance = "Відстань"
        static let duration = "Тривалість"

        static let activationSection = "Нагадування про запуск"
        static let activationFooter = "Прийде в обрані дні, якщо сесію ще не запущено."
        static let time = "Час"

        static let reconnectSection = "Перепідключення до MacBook"
        static let reconnectFooter = "Збірки, встановлені з Xcode з безкоштовним Apple ID, працюють 7 днів. Застосунок нагадає підключити iPhone до Mac і перевстановити збірку. Додатково приходить останнє нагадування за 3 години до кінця."
        static let leadDays = "Нагадати за"
        static let fallbackPeriod = "Термін дії (якщо невідомий)"
        static let expiry = "Збірка дійсна до"
        static let expiryUnknown = "Невідомо"
        static let sourceProfile = "з профілю підпису"
        static let sourceEstimated = "оцінка від дати встановлення"

        static let notificationsSection = "Сповіщення"
        static let permission = "Дозвіл"
        static let permissionGranted = "Надано"
        static let permissionDenied = "Заборонено"
        static let permissionUnknown = "Не запитано"
        static let openSystemSettings = "Системні налаштування"
        static let test = "Надіслати тестове сповіщення"
        static let testFooter = "Сповіщення прийде через 5 секунд. Згорни застосунок, щоб побачити його на заблокованому екрані."
        static let pending = "Заплановано сповіщень"

        static let aboutSection = "Про застосунок"
        static let version = "Версія"
        static let reset = "Скинути налаштування"
        static let resetConfirm = "Повернути всі налаштування за замовчуванням?"

        static func minutes(_ n: Int) -> String { "\(n) хв" }
        static func seconds(_ n: Int) -> String { "\(n) с" }
        static func meters(_ n: Int) -> String { "\(n) м" }
        static func days(_ n: Int) -> String { "\(n) \(UkrainianPlural.form(n, one: "день", few: "дні", many: "днів"))" }
        static func leadDays(_ n: Int) -> String { n == 0 ? "у день завершення" : days(n) }
    }

    static func weekdayShort(_ day: Weekday) -> String {
        switch day {
        case .monday: return "Пн"
        case .tuesday: return "Вт"
        case .wednesday: return "Ср"
        case .thursday: return "Чт"
        case .friday: return "Пт"
        case .saturday: return "Сб"
        case .sunday: return "Нд"
        }
    }

    static func kindTitle(_ kind: ReminderKind) -> String {
        switch kind {
        case .eyeBreak: return "Перерва для очей"
        case .walkBreak: return "Прогулянка"
        case .activation: return "Запуск"
        case .reconnect: return "Перепідключення"
        case .resumeNeeded: return "Продовження"
        }
    }
}

/// Date formatting with the Ukrainian locale.
enum Format {
    static let locale = Locale(identifier: "uk_UA")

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
