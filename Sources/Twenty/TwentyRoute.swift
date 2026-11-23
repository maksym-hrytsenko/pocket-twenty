import TwentyCore

/// Tabs of the module's root screen.
enum TwentyTab: Hashable {
    case home, stats, settings
}

/// Deep-link routes of 20·20·20 (`pockethub://twenty/<route>`): notifications carry
/// them, and the hub hands them to `ModuleContext.onOpenRoute`.
enum TwentyRoute {
    static let home = "home"
    /// Home tab; the break timer itself is opened from the notification payload.
    static let breakTimer = "break"
    static let history = "history"
    static let settings = "settings"

    /// Route a notification of this kind opens.
    static func route(for kind: ReminderKind) -> String {
        switch kind {
        case .eyeBreak, .walkBreak: breakTimer
        case .activation, .reconnect, .resumeNeeded: home
        }
    }

    /// Tab a route shows; unknown routes fall back to the home tab.
    static func tab(for route: String) -> TwentyTab {
        switch route {
        case history: .stats
        case settings: .settings
        default: .home
        }
    }
}
