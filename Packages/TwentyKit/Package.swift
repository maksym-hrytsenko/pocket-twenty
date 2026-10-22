// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "TwentyKit",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "ReminderCore", targets: ["ReminderCore"]),
        .library(name: "ReminderStorage", targets: ["ReminderStorage"]),
        .library(name: "ReminderNotifications", targets: ["ReminderNotifications"]),
    ],
    targets: [
        // Pure domain logic: models, settings, schedule planning, statistics. No system frameworks besides Foundation.
        .target(name: "ReminderCore"),
        // Persistence of settings, session and history.
        .target(name: "ReminderStorage", dependencies: ["ReminderCore"]),
        // UserNotifications adapter: turns a plan into pending notification requests.
        .target(name: "ReminderNotifications", dependencies: ["ReminderCore"]),
        .testTarget(name: "ReminderCoreTests", dependencies: ["ReminderCore"]),
        .testTarget(name: "ReminderStorageTests", dependencies: ["ReminderStorage"]),
    ]
)
