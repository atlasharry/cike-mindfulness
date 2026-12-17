import XCTest
@testable import NowMindfulCore

final class QuietSessionTests: XCTestCase {
    func testForegroundTimeAndOneEndOnly() {
        var sit = QuietSession(minutes: 3)
        XCTAssertEqual(sit.phase, .ready)
        sit.start(at: 100)
        sit.start(at: 150)
        sit.pause(at: 160)
        sit.pause(at: 161)
        XCTAssertEqual(sit.remaining(at: 280), 120)
        XCTAssertFalse(sit.finishIfDue(at: 501))
        sit.start(at: 502)
        XCTAssertFalse(sit.finishIfDue(at: 621.8))
        XCTAssertTrue(sit.finishIfDue(at: 622))
        XCTAssertFalse(sit.finishIfDue(at: 623))
        sit.start(at: 625)
        XCTAssertEqual(sit.phase, .rested)
        XCTAssertEqual(sit.remaining(at: 625), 0)
    }

    func testExplicitlyUnlimitedAndNoLateChimeOnInterruption() {
        var free = QuietSession(minutes: 0)
        free.start(at: 0)
        XCTAssertNil(free.remaining(at: 100_000))
        XCTAssertFalse(free.finishIfDue(at: 100_000))
        var timed = QuietSession(minutes: 1)
        timed.start(at: 0)
        timed.pause(at: 61)
        XCTAssertEqual(timed.phase, .rested)
        XCTAssertFalse(timed.finishIfDue(at: 99))
    }

    func testFirstVisitAndUpgradeChooseOneMinuteAndPetals() throws {
        let old = try JSONDecoder().decode(UserPreferences.self, from: Data(#"{"appearance":"dark"}"#.utf8))
        for prefs in [UserPreferences(), old] {
            XCTAssertEqual(prefs.practiceLength, .minute)
            XCTAssertEqual(prefs.timePicture, .petals)
            XCTAssertEqual(QuietSession(length: prefs.practiceLength).duration, 60)
        }
        XCTAssertEqual(old.appearance, .dark)
    }

    func testPetalsAndWaterShareElapsedForegroundTime() {
        var clock = PracticeTime(.half)
        clock.setRunning(true, at: 10)
        clock.setRunning(false, at: 25)
        XCTAssertEqual(clock.fraction(at: 120), 0.5)
        XCTAssertFalse(clock.settleIfDue(at: 120))
        clock.setRunning(true, at: 120)
        XCTAssertTrue(clock.settleIfDue(at: 135))
        XCTAssertFalse(clock.settleIfDue(at: 136))
        XCTAssertEqual(clock.fraction(at: 136), 1)
        XCTAssertFalse(clock.running)
        XCTAssertNil(PracticeTime(.free).remaining(at: 100_000))
    }

    func testRouteOutOfQuietSitWaitsForDismissal() {
        var state = PresentationCoordinator(initial: .sit)
        state.didAppear(.sit)
        XCTAssertNil(state.request(.practice("hands-contact")))
        XCTAssertTrue(state.isDismissing)
        XCTAssertEqual(state.didDismiss(), .practice("hands-contact"))
    }
}
