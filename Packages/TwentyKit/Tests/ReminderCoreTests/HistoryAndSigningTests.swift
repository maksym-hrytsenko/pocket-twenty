import XCTest
@testable import ReminderCore

final class HistoryStatsTests: XCTestCase {
    let stats = HistoryStats(calendar: testCalendar)

    private func entry(_ scheduledAt: Date, _ outcome: ReminderOutcome, _ kind: ReminderKind = .eyeBreak) -> HistoryEntry {
        HistoryEntry(kind: kind, scheduledAt: scheduledAt, outcome: outcome, recordedAt: scheduledAt)
    }

    func testDailyBuckets() {
        let entries = [
            entry(date(2026, 10, 19, 10), .done),
            entry(date(2026, 10, 19, 11), .skipped),
            entry(date(2026, 10, 21, 10), .missed),
            entry(date(2026, 10, 1, 10), .done), // outside range
        ]
        let days = stats.daily(entries, days: 7, endingAt: date(2026, 10, 22, 12))
        XCTAssertEqual(days.count, 7)
        XCTAssertEqual(days.last?.day, date(2026, 10, 22))
        let monday = days.first { $0.day == date(2026, 10, 19) }
        XCTAssertEqual(monday?.done, 1)
        XCTAssertEqual(monday?.skipped, 1)
        XCTAssertEqual(monday?.completionRate, 0.5)
        XCTAssertEqual(days.reduce(0) { $0 + $1.total }, 3)
    }

    func testStreakCountsFromYesterdayWhenTodayEmpty() {
        let entries = [
            entry(date(2026, 10, 19, 10), .done),
            entry(date(2026, 10, 20, 10), .done),
            entry(date(2026, 10, 21, 10), .done),
        ]
        XCTAssertEqual(stats.streak(entries, now: date(2026, 10, 22, 8)), 3)
        XCTAssertEqual(stats.streak(entries, now: date(2026, 10, 23, 8)), 0)
    }

    func testSummaryFiltersByKind() {
        let entries = [
            entry(date(2026, 10, 22, 10), .done, .eyeBreak),
            entry(date(2026, 10, 22, 11), .done, .walkBreak),
        ]
        XCTAssertEqual(stats.summary(entries, on: date(2026, 10, 22, 20), kind: .walkBreak).done, 1)
        XCTAssertEqual(stats.summary(entries, on: date(2026, 10, 22, 20)).done, 2)
    }
}

final class SigningTests: XCTestCase {
    func testParsesExpirationFromProfileEnvelope() {
        let plist = """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0"><dict><key>ExpirationDate</key><date>2026-10-29T08:15:00Z</date></dict></plist>
        """
        var data = Data([0x30, 0x82, 0x01, 0xFF]) // fake CMS header bytes
        data.append(Data(plist.utf8))
        data.append(Data([0x00, 0xA0]))

        let expected = ISO8601DateFormatter().date(from: "2026-10-29T08:15:00Z")
        XCTAssertEqual(ProvisioningProfile.expirationDate(from: data), expected)
    }

    func testGarbageReturnsNil() {
        XCTAssertNil(ProvisioningProfile.expirationDate(from: Data("nothing here".utf8)))
    }

    func testSettingsDecodeWithMissingKeys() throws {
        let json = #"{"eyeBreak":{"intervalMinutes":25}}"#
        let settings = try JSONDecoder().decode(AppSettings.self, from: Data(json.utf8))
        XCTAssertEqual(settings.eyeBreak.intervalMinutes, 25)
        XCTAssertEqual(settings.eyeBreak.distanceMeters, 20)
        XCTAssertEqual(settings.walkBreak, WalkBreakSettings())
    }
}
