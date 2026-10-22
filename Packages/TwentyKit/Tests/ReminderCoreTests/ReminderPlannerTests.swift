import XCTest
@testable import ReminderCore

final class ReminderPlannerTests: XCTestCase {
    let planner = ReminderPlanner(calendar: testCalendar)

    private func settings(_ configure: (inout AppSettings) -> Void = { _ in }) -> AppSettings {
        var settings = AppSettings.default
        settings.activation.isEnabled = false
        settings.reconnect.isEnabled = false
        configure(&settings)
        return settings
    }

    // MARK: Breaks

    func testNoBreaksWithoutSession() {
        let plan = planner.plan(settings: settings(), session: nil, signing: nil, now: date(2026, 10, 19, 10))
        XCTAssertTrue(plan.isEmpty)
    }

    func testEyeBreaksEveryTwentyMinutesFromSessionStart() {
        let now = date(2026, 10, 19, 10, 5)
        let plan = planner.plan(settings: settings { $0.walkBreak.isEnabled = false }, session: Session(startedAt: now), signing: nil, now: now)

        XCTAssertTrue(plan.prefix(3).allSatisfy { $0.kind == .eyeBreak })
        XCTAssertEqual(plan.prefix(3).map(\.fireDate), [date(2026, 10, 19, 10, 25), date(2026, 10, 19, 10, 45), date(2026, 10, 19, 11, 5)])
    }

    func testBreaksIgnoreTimeOfDayAndWeekday() {
        let now = date(2026, 10, 24, 22, 30) // Saturday evening
        let plan = planner.plan(settings: settings(), session: Session(startedAt: now), signing: nil, now: now)
        XCTAssertEqual(plan.first?.fireDate, date(2026, 10, 24, 22, 50))
        XCTAssertEqual(plan.first?.kind, .eyeBreak)
    }

    func testWalkReplacesCoincidingEyeBreak() {
        let now = date(2026, 10, 19, 9)
        let plan = planner.plan(settings: settings(), session: Session(startedAt: now), signing: nil, now: now)
        let firstSixHours = plan.filter { $0.fireDate <= date(2026, 10, 19, 15) }

        XCTAssertEqual(firstSixHours.filter { $0.fireDate == date(2026, 10, 19, 11) }.map(\.kind), [.walkBreak])
        XCTAssertEqual(firstSixHours.filter { $0.kind == .walkBreak }.count, 3) // 11, 13, 15
        XCTAssertEqual(firstSixHours.filter { $0.kind == .eyeBreak }.count, 18 - 3)
    }

    func testBreaksOnlyAfterNow() {
        let start = date(2026, 10, 19, 9)
        let now = date(2026, 10, 19, 9, 40)
        let plan = planner.plan(settings: settings { $0.walkBreak.isEnabled = false }, session: Session(startedAt: start), signing: nil, now: now)
        XCTAssertEqual(plan.first?.fireDate, date(2026, 10, 19, 10))
    }

    func testOverflowAddsResumeReminder() {
        let now = date(2026, 10, 19, 9)
        let plan = planner.plan(settings: settings(), session: Session(startedAt: now), signing: nil, now: now)
        XCTAssertEqual(plan.count, planner.budget)
        XCTAssertEqual(plan.last?.kind, .resumeNeeded)
        XCTAssertEqual(plan.filter { $0.kind == .resumeNeeded }.count, 1)
    }

    func testNoBreaksWhenBothDisabled() {
        let s = settings {
            $0.eyeBreak.isEnabled = false
            $0.walkBreak.isEnabled = false
        }
        let now = date(2026, 10, 19, 9)
        XCTAssertTrue(planner.plan(settings: s, session: Session(startedAt: now), signing: nil, now: now).isEmpty)
    }

    // MARK: Activation

    func testActivationOnSelectedDaysOnly() {
        let s = settings { $0.activation.isEnabled = true }
        let plan = planner.plan(settings: s, session: nil, signing: nil, now: date(2026, 10, 19, 10))
        // Monday 09:00 already passed; Tue–Fri this week + Mon–Fri next week + Mon of the third.
        XCTAssertTrue(plan.allSatisfy { $0.kind == .activation })
        XCTAssertEqual(plan.first?.fireDate, date(2026, 10, 20, 9))
        XCTAssertFalse(plan.contains { Weekday(of: $0.fireDate, calendar: testCalendar) == .saturday })
    }

    func testActivationSkippedWhileSessionActive() {
        let s = settings { $0.activation.isEnabled = true }
        let now = date(2026, 10, 19, 8)
        let plan = planner.plan(settings: s, session: Session(startedAt: now), signing: nil, now: now)
        XCTAssertTrue(plan.allSatisfy { $0.kind != .activation })
    }

    // MARK: Reconnect

    func testReconnectReminders() {
        let s = settings { $0.reconnect.isEnabled = true }
        let signing = SigningInfo(expiresAt: date(2026, 10, 25, 14), source: .provisioningProfile)
        let plan = planner.plan(settings: s, session: nil, signing: signing, now: date(2026, 10, 19, 10))
        XCTAssertEqual(plan.map(\.fireDate), [date(2026, 10, 24, 10), date(2026, 10, 25, 11)])
        XCTAssertTrue(plan.allSatisfy { $0.kind == .reconnect })
    }

    func testNoReconnectAfterExpiry() {
        let s = settings { $0.reconnect.isEnabled = true }
        let signing = SigningInfo(expiresAt: date(2026, 10, 18), source: .estimated)
        XCTAssertTrue(planner.plan(settings: s, session: nil, signing: signing, now: date(2026, 10, 19)).isEmpty)
    }

    func testPlanNeverExceedsBudget() {
        var s = settings()
        s.activation.isEnabled = true
        s.activation.weekdays = Set(Weekday.allCases)
        s.reconnect.isEnabled = true
        s.eyeBreak.intervalMinutes = 5
        let now = date(2026, 10, 19, 9)
        let plan = planner.plan(
            settings: s,
            session: Session(startedAt: now),
            signing: SigningInfo(expiresAt: date(2026, 10, 26), source: .estimated),
            now: now
        )
        XCTAssertLessThanOrEqual(plan.count, ReminderPlanner.systemPendingLimit)
        XCTAssertEqual(Set(plan.map(\.id)).count, plan.count)
    }
}
