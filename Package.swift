// swift-tools-version:6.0
import PackageDescription

// 20·20·20 as a Pocket module. It is built only inside the Pocket hub, which places this
// package next to pocket-kit (../pocket-kit). For standalone work clone pocket-kit next to this repo.
let package = Package(
    name: "pocket-twenty",
    defaultLocalization: "uk",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "Twenty", targets: ["Twenty"]),
    ],
    dependencies: [
        .package(name: "pocket-kit", path: "../pocket-kit"),
    ],
    targets: [
        // Pure domain logic: models, settings, schedule planning, statistics. Foundation only.
        .target(name: "TwentyCore"),
        // Persistence of settings, session and history.
        .target(name: "TwentyStorage", dependencies: ["TwentyCore"]),
        // Hub module: screens, notifications, localization.
        .target(
            name: "Twenty",
            dependencies: ["TwentyCore", "TwentyStorage", .product(name: "PocketKit", package: "pocket-kit")],
            resources: [.process("Resources")]
        ),
        .testTarget(name: "TwentyCoreTests", dependencies: ["TwentyCore"]),
        .testTarget(name: "TwentyStorageTests", dependencies: ["TwentyStorage"]),
        .testTarget(name: "TwentyTests", dependencies: ["Twenty"]),
    ],
    swiftLanguageModes: [.v5]
)
