import Foundation
import Testing
import UIKit
import PocketKit
import TwentyCore
@testable import Twenty

@MainActor
@Suite struct TwentyTests {
    @Test func manifestIsLocalized() {
        let manifest = TwentyModule.manifest
        #expect(!manifest.name.isEmpty)
        #expect(manifest.summary != "twenty.summary")
        #expect(manifest.presentation == .fullScreen)
    }

    @Test func localizationsHaveIdenticalKeys() throws {
        func keys(_ language: String) throws -> Set<String> {
            let url = try #require(Bundle.module.url(forResource: "Localizable", withExtension: "strings", subdirectory: nil, localization: language))
            let dictionary = try #require(NSDictionary(contentsOf: url) as? [String: String])
            return Set(dictionary.keys)
        }
        let uk = try keys("uk")
        #expect(!uk.isEmpty)
        #expect(uk == (try keys("ru")))
        #expect(uk == (try keys("en")))
        #expect(uk.allSatisfy { $0.hasPrefix("twenty.") })
    }

    @Test func pluralCategories() {
        #expect(Plural.category(1, languageCode: "uk") == "one")
        #expect(Plural.category(3, languageCode: "uk") == "few")
        #expect(Plural.category(11, languageCode: "uk") == "many")
        #expect(Plural.category(21, languageCode: "ru") == "one")
        #expect(Plural.category(1, languageCode: "en") == "one")
        #expect(Plural.category(2, languageCode: "en") == "many")
    }

    @Test func notificationPayloadRoundTrip() throws {
        let reminder = PlannedReminder(kind: .walkBreak, fireDate: Date(timeIntervalSince1970: 1_800_000_000))
        var info = NotificationPayload.userInfo(for: reminder)
        info[ModuleNotifier.actionKey] = NotificationIDs.Action.done
        let payload = try #require(NotificationPayload(userInfo: info))
        #expect(payload.kind == .walkBreak)
        #expect(payload.scheduledAt == reminder.fireDate)
        #expect(payload.requestIdentifier == reminder.id)
        #expect(NotificationPayload(userInfo: ["kind": "nope"]) == nil)
    }

    @Test func notificationsCarryDeepLinkRoutes() {
        #expect(TwentyRoute.route(for: .eyeBreak) == "break")
        #expect(TwentyRoute.route(for: .walkBreak) == "break")
        #expect(TwentyRoute.route(for: .activation) == "home")
        #expect(TwentyRoute.tab(for: "break") == .home)
        #expect(TwentyRoute.tab(for: "history") == .stats)
        #expect(TwentyRoute.tab(for: "settings") == .settings)
        #expect(TwentyRoute.tab(for: "") == .home)
        #expect(TwentyRoute.tab(for: "unknown/route") == .home)
    }

    @MainActor @Test func openingARouteSelectsItsTab() {
        let model = TwentyModel(context: .preview(moduleID: "twenty-route-test"))
        model.open(route: "settings")
        #expect(model.selectedTab == .settings)
        model.open(route: "break")
        #expect(model.selectedTab == .home)
    }

    @Test func breaksAndActivationHaveActionCategories() {
        #expect(NotificationScheduler.category(for: .eyeBreak) == NotificationIDs.Category.breakReminder)
        #expect(NotificationScheduler.category(for: .activation) == NotificationIDs.Category.activation)
        #expect(NotificationScheduler.category(for: .resumeNeeded) == nil)
    }

    @Test func plannerStaysWithinModuleBudget() {
        let planner = ReminderPlanner(budget: TwentyModel.notificationBudget)
        var settings = AppSettings()
        settings.eyeBreak.intervalMinutes = 5
        let plan = planner.plan(settings: settings, session: Session(startedAt: Date()), signing: nil, now: Date())
        #expect(plan.count <= TwentyModel.notificationBudget)
        #expect(!plan.contains { $0.kind == .reconnect })
    }

    @Test func iconImageLoadsFromModuleBundle() throws {
        let icon = TwentyModule.manifest.icon
        let name = try #require(icon.imageName)
        #expect(UIImage(named: name, in: icon.imageBundle, compatibleWith: nil) != nil)
    }
}
