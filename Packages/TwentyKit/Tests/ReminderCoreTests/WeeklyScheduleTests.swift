import XCTest
@testable import ReminderCore

final class WeeklyScheduleTests: XCTestCase {
    let workdays = WeeklySchedule(weekdays: Weekday.workdays, start: TimeOfDay(hour: 9), end: TimeOfDay(hour: 18))

    func testWindowOnWorkday() {
        let window = workdays.window(on: date(2026, 10, 19, 12), calendar: testCalendar)
        XCTAssertEqual(window?.start, date(2026, 10, 19, 9))
        XCTAssertEqual(window?.end, date(2026, 10, 19, 18))
    }

    func testNoWindowOnWeekend() {
        XCTAssertNil(workdays.window(on: date(2026, 10, 24, 12), calendar: testCalendar))
    }

    func testWindowContainingExcludesEnd() {
        XCTAssertNotNil(workdays.window(containing: date(2026, 10, 19, 9), calendar: testCalendar))
        XCTAssertNil(workdays.window(containing: date(2026, 10, 19, 18), calendar: testCalendar))
    }

    func testCurrentOrNextWindowSkipsWeekend() {
        let window = workdays.currentOrNextWindow(from: date(2026, 10, 23, 19), calendar: testCalendar)
        XCTAssertEqual(window?.start, date(2026, 10, 26, 9))
    }

    func testWindowsInRange() {
        let windows = workdays.windows(from: date(2026, 10, 19, 12), to: date(2026, 10, 26, 0), calendar: testCalendar)
        XCTAssertEqual(windows.count, 5)
        XCTAssertEqual(windows.first?.start, date(2026, 10, 19, 9))
    }

    func testInvalidScheduleHasNoWindows() {
        let inverted = WeeklySchedule(weekdays: Weekday.workdays, start: TimeOfDay(hour: 18), end: TimeOfDay(hour: 9))
        XCTAssertFalse(inverted.isValid)
        XCTAssertTrue(inverted.windows(from: date(2026, 10, 19), to: date(2026, 10, 26), calendar: testCalendar).isEmpty)
    }
}
