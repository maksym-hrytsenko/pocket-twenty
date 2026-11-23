import SwiftUI
import PocketKit

/// Entry point the Pocket hub uses (see `entry` in pocket-module.json).
public enum TwentyModule: HubModule {
    public static var manifest: ModuleManifest {
        ModuleManifest(
            name: String(localized: "twenty.name", bundle: .module),
            summary: String(localized: "twenty.summary", bundle: .module),
            icon: ModuleIcon(image: "TwentyIcon", bundle: .module, symbol: "eye", tint: .teal),
            presentation: .fullScreen
        )
    }

    /// Reminders must keep flowing while the module is closed: plan on every launch,
    /// on every hub refresh, and answer notification actions without opening the screen.
    public static func didLaunch(context: ModuleContext) {
        let model = TwentyRuntime.model(for: context)
        context.onRefresh { await model.refresh() }
        context.onNotificationTap { payload in
            Task { await model.handleNotificationResponse(payload) }
        }
        context.onOpenRoute { route in model.open(route: route) }
        Task { await model.launch() }
    }

    public static func makeRootView(context: ModuleContext) -> some View {
        TwentyRootView(onExit: context.exitToHub)
            .environmentObject(TwentyRuntime.model(for: context))
    }
}

/// Keeps the one model of the running module (created in `didLaunch`).
@MainActor
enum TwentyRuntime {
    private static var models: [String: TwentyModel] = [:]

    static func model(for context: ModuleContext) -> TwentyModel {
        if let model = models[context.moduleID] { return model }
        let model = TwentyModel(context: context)
        models[context.moduleID] = model
        return model
    }
}
