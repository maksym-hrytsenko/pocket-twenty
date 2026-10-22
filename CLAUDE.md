# CLAUDE.md

Правила розробки застосунку **20·20·20** (iOS, SwiftUI) для людей і AI-асистентів.

## Мови

- **Код англійською**: імена типів, функцій, змінних, коментарі, повідомлення комітів.
- **Документація українською**: README, `docs/`, цей файл.
- **Тексти інтерфейсу українською**: UI — лише в `App/Sources/Localization/Strings.swift`, сповіщення — лише в `Packages/TwentyKit/Sources/ReminderNotifications/NotificationTexts.swift`. Не пиши рядки UI прямо у View.
- Множину рахуй через `UkrainianPlural`, дати форматуй через `Format` (локаль `uk_UA`).

## Структура та межі модулів

- `ReminderCore`: лише `Foundation`, без побічних ефектів, без `UserDefaults`, `UNUserNotificationCenter`, `Bundle.main`, `Date()` усередині логіки. Час, календар і стан передаються параметрами.
- **Будь-яке правило «коли надсилати» живе в `ReminderPlanner`**, а не в `AppModel` чи View.
- `ReminderStorage`: тільки збереження. `ReminderNotifications`: тільки трансляція плану в `UNNotificationRequest`.
- `AppModel` координує модулі й тримає стан для UI; бізнес-правил там немає.
- Залежності йдуть тільки в напрямку `App → Notifications/Storage → Core`.

## Обов'язкові правила

- **Ліміт 64 нотифікацій.** Нічого не додавай в обхід `ReminderPlanner`; новий вид нагадування має вміщатися в бюджет планувальника.
- **Сумісність збережених даних.** Нове поле в налаштуваннях отримує дефолт і рядок `decodeIfPresent ... ?? default` у `init(from:)`. Ключі `settings.v1` / `session.v1` / `history.json` не перейменовуй без міграції.
- Нове налаштування → дефолт в `AppSettings`, межі в `SettingsLimits`, рядок у `SettingsView`, тексти в `Strings`, опис у `docs/FEATURES.md`.
- Новий вид нагадування → `ReminderKind`, планування в `ReminderPlanner`, тексти й категорія в `NotificationScheduler`, `tint`/`symbol` у `Theme.swift`, тести.
- Зміна логіки розкладу йде разом із тестами в `ReminderPlannerTests` (фіксований календар `Europe/Kyiv`, 2026-10-19 — понеділок).
- Тема темна: кольори лише з `Theme`, контейнери через `Card`.
- **Перерви не мають розкладу**: вони відлічуються від `Session.startedAt` і тривають до паузи. Дні й час налаштовуються лише для нагадування про запуск. Не додавай «робочих годин», які обмежують перерви, без явного запиту.

## Команди

```bash
make test      # юніт-тести пакета (запускай після кожної зміни в TwentyKit)
make project   # перегенерувати Twenty.xcodeproj після зміни project.yml або додавання файлів
make build     # збірка для симулятора
make device    # збірка, встановлення й запуск на підключеному iPhone (DEVICE у Config/Local.mk)
```

- `Twenty.xcodeproj` генерується і **не комітиться**. Налаштування проєкту змінюй у `project.yml` / `Config/*.xcconfig`, а не в Xcode.
- Особисті дані підпису й назва пристрою — тільки в `Config/Local.xcconfig` і `Config/Local.mk` (обидва git-ignored).

## Процес

- Перед комітом: `make test` і `make build` без помилок. Якщо телефон підключено, перевір на ньому через `make device`.
- Комміти невеликі й логічні, повідомлення англійською в наказовому способі («Add walk break timer»).
- Змінюючи поведінку, онови `docs/FEATURES.md`; змінюючи модулі чи потоки даних — `docs/ARCHITECTURE.md`; ідеї на майбутнє записуй у `docs/ROADMAP.md`.
