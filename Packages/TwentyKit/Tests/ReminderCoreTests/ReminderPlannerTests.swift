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
        let session = Session.start(at: now, settings: settings(), calendar: testCalendar)
        let plan = planner.plan(settings: settings { $0.walkBreak.isEnabled = false }, session: session, signing: nil, now: now)

        XCTAssertEqual(plan.first?.kind, .eyeBreak)
        XCTAssertEqual(plan.first?.fireDate, date(2026, 10, 19, 10, 25))
        XCTAssertEqual(plan.last?.fireDate, date(2026, 10, 19, 17, 45))
        XCTAssertEqual(plan.count, 23)
    }

    func testWalkReplacesCoincidingEyeBreak() {
        let now = date(2026, 10, 19, 9)
        let session = Session.start(at: now, settings: settings(), calendar: testCalendar)
        let plan = planner.plan(settings: settings(), session: session, signing: nil, now: now)

        let at11 = plan.filter { $0.fireDate == date(2026, 10, 19, 11) }
        XCTAssertEqual(at11.map(\.kind), [.walkBreak])
        XCTAssertEqual(plan.filter { $0.kind == .walkBreak }.count, 4) // 11, 13, 15, 17
        XCTAssertEqual(plan.filter { $0.kind == .eyeBreak }.count, 26 - 4)
    }

    func testSessionStartedBeforeWindowAnchorsAtWindowStart() {
        let now = date(2026, 10, 19, 8, 30)
        let session = Session.start(at: now, settings: settings(), calendar: testCalendar)
        let plan = planner.plan(settings: settings(), session: session, signing: nil, now: now)
        XCTAssertEqual(plan.first?.fireDate, date(2026, 10, 19, 9, 20))
    }

    func testAutoPauseStopsAtWindowEnd() {
        let now = date(2026, 10, 19, 17)
        let session = Session.start(at: now, settings: settings(), calendar: testCalendar)
        XCTAssertEqual(session.endsAt, date(2026, 10, 19, 18))
        let plan = planner.plan(settings: settings(), session: session, signing: nil, now: now)
        XCTAssertTrue(plan.allSatisfy { $0.fireDate < date(2026, 10, 19, 18) })
    }

    func testContinuousSessionOverflowAddsResumeReminder() {
        let s = settings { $0.autoPauseAfterActiveHours = false }
        let now = date(2026, 10, 19, 9)
        let session = Session.start(at: now, settings: s, calendar: testCalendar)
        XCTAssertNil(session.endsAt)

        let plan = planner.plan(settings: s, session: session, signing: nil, now: now)
        XCTAssertEqual(plan.count, planner.budget)
        XCTAssertEqual(plan.last?.kind, .resumeNeeded)
        XCTAssertEqual(plan.filter { $0.kind == .resumeNeeded }.count, 1)
    }

    func testBreaksOnlyAfterNow() {
        let start = date(2026, 10, 19, 9)
        let now = date(2026, 10, 19, 9, 40)
        let session = Session.start(at: start, settings: settings(), calendar: testCalendar)
        let plan = planner.plan(settings: settings { $0.walkBreak.isEnabled = false }, session: session, signing: nil, now: now)
        XCTAssertEqual(plan.first?.fireDate, date(2026, 10, 19, 10))
    }

    func testOutsideActiveHoursSessionWaitsForNextWindow() {
        let now = date(2026, 10, 24, 12) // Saturday
        let session = Session.start(at: now, settings: settings(), calendar: testCalendar)
        XCTAssertEqual(session.endsAt, date(2026, 10, 26, 18))
        let plan = planner.plan(settings: settings(), session: session, signing: nil, now: now)
        XCTAssertEqual(plan.first?.fireDate, date(2026, 10, 26, 9, 20))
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
        let session = Session.start(at: now, settings: s, calendar: testCalendar)
        let plan = planner.plan(settings: s, session: session, signing: nil, now: now)
        let activations = plan.filter { $0.kind == .activation }
        XCTAssertEqual(activations.first?.fireDate, date(2026, 10, 20, 9))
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
        var s = settings { $0.autoPauseAfterActiveHours = false }
        s.activation.isEnabled = true
        s.activation.weekdays = Set(Weekday.allCases)
        s.reconnect.isEnabled = true
        s.eyeBreak.intervalMinutes = 5
        let now = date(2026, 10, 19, 9)
        let plan = planner.plan(
            settings: s,
            session: Session.start(at: now, settings: s, calendar: testCalendar),
            signing: SigningInfo(expiresAt: date(2026, 10, 26), source: .estimated),
            now: now
        )
        XCTAssertLessThanOrEqual(plan.count, ReminderPlanner.systemPendingLimit)
        XCTAssertEqual(Set(plan.map(\.id)).count, plan.count)
    }
}
