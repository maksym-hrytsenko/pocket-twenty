import XCTest
import ReminderCore
@testable import ReminderStorage

final class StorageTests: XCTestCase {
    func testSettingsRoundTrip() {
        let defaults = UserDefaults(suiteName: "test.\(UUID().uuidString)")!
        let store = SettingsStore(defaults: defaults)
        XCTAssertEqual(store.loadSettings(), .default)

        var settings = AppSettings.default
        settings.eyeBreak.intervalMinutes = 30
        store.saveSettings(settings)
        XCTAssertEqual(store.loadSettings().eyeBreak.intervalMinutes, 30)

        let session = Session(startedAt: Date(timeIntervalSince1970: 1_000), endsAt: nil)
        store.saveSession(session)
        XCTAssertEqual(store.loadSession(), session)
        store.saveSession(nil)
        XCTAssertNil(store.loadSession())
    }

    func testHistoryReplacesSameReminderAndPrunesOld() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("history-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = HistoryStore(fileURL: url, retentionDays: 10)
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let slot = now.addingTimeInterval(-600)

        store.record([HistoryEntry(kind: .eyeBreak, scheduledAt: slot, outcome: .missed, recordedAt: now)], now: now)
        store.record([HistoryEntry(kind: .eyeBreak, scheduledAt: slot, outcome: .done, recordedAt: now)], now: now)
        let old = now.addingTimeInterval(-20 * 86_400)
        let entries = store.record([HistoryEntry(kind: .walkBreak, scheduledAt: old, outcome: .done, recordedAt: old)], now: now)

        XCTAssertEqual(entries.count, 1)
        XCTAssertEqual(entries.first?.outcome, .done)
        XCTAssertEqual(store.load().count, 1)
    }
}
