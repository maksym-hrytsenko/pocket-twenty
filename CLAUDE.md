# CLAUDE.md

Правила розробки модуля **20·20·20** для хабу Pocket.

- Це окремий застосунок в окремому репозиторії. У хаб він потрапляє **лише** через контракт `HubModule` з `pocket-kit` і файл `pocket-module.json`.
- Залежності: тільки `pocket-kit` (шлях `../pocket-kit`) і системні фреймворки. **Ніколи** не залежи від інших модулів Pocket і не імпортуй код хабу.
- Код, імена й коментарі англійською; тексти інтерфейсу — тільки в `Resources/{uk,ru,en}.lproj/Localizable.strings` з префіксом `twenty.`, через `bundle: .module`.
- Дані зберігай тільки в `context.defaults` (`@AppStorage(..., store: context.defaults)`) і `context.storageDirectory`. Сповіщення — тільки через `context.notifier.schedule(…, route:)`: назву застосунку, іконку, групування й посилання додає хаб, тож у `title` назву не дублюй; екран за маршрутом відкривай у `context.onOpenRoute`.
- Не створюй `NavigationStack` у кореневому екрані: його дає хаб (для `presentation: .hubNavigation`).
- Тема системна: використовуй семантичні кольори (`.primary`, `.secondary`, `Color(.systemBackground)`), не задавай `preferredColorScheme`.
- Імена Swift-таргетів починай з `Twenty`, щоб не конфліктувати з іншими модулями в хабі.
- Новий системний дозвіл → додай його в `permissions` у `pocket-module.json` (список значень — `ModulePermission` у pocket-kit).
- Перед комітом: `make test` (тести на iOS Simulator); якщо змінювався інтерфейс — `make local` у хабі й перевірка на телефоні.

## Особливості 20·20·20

- Логіка розкладу — тільки в `TwentyCore` (без UIKit/UserNotifications), з тестами. Модель і екрани її лише викликають.
- Сповіщення плануються ковзним вікном не більше `TwentyModel.notificationBudget` (40): ліміт 64 спільний для всіх модулів хабу.
- Ніколи не викликай `UNUserNotificationCenter` напряму: тільки `context.notifier` (інакше зачепиш сповіщення інших модулів).
- Усе, що має працювати без відкритого екрана (доплановування, кнопки сповіщень), реєструється в `TwentyModule.didLaunch`.
