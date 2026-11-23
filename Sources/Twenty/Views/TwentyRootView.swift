import TwentyCore
import SwiftUI

struct TwentyRootView: View {
    @EnvironmentObject private var model: TwentyModel
    let onExit: () -> Void

    var body: some View {
        TabView(selection: $model.selectedTab) {
            HomeView()
                .tabItem { Label(Strings.Tab.home, systemImage: "timer") }
                .tag(TwentyTab.home)
            HistoryView()
                .tabItem { Label(Strings.Tab.stats, systemImage: "chart.bar.fill") }
                .tag(TwentyTab.stats)
            SettingsView()
                .tabItem { Label(Strings.Tab.settings, systemImage: "slider.horizontal.3") }
                .tag(TwentyTab.settings)
        }
        .tint(Theme.eye)
        .sheet(item: $model.activeBreak) { payload in
            BreakView(kind: payload.kind, settings: model.settings) { outcome in
                model.record(kind: payload.kind, scheduledAt: payload.scheduledAt, outcome: outcome)
                model.activeBreak = nil
            }
            .presentationDetents([.medium])
        }
        .environment(\.exitToHub, onExit)
        .task { await model.requestAuthorizationIfNeeded() }
    }
}
