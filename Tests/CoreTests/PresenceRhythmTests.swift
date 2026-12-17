import Foundation
import XCTest
@testable import NowMindfulCore

final class PresenceRhythmTests: XCTestCase {
    func testReversalBoundariesHaveUnambiguousDirectionAndIndex() {
        let start = PresenceRhythm.breath(at: 0)
        XCTAssertTrue(start.isOpening)
        XCTAssertEqual(start.openingAmount, 0, accuracy: 1e-12)
        XCTAssertEqual(start.halfCycle, 0)
        XCTAssertTrue(PresenceRhythm.breath(at: 3.999).isOpening)

        let open = PresenceRhythm.breath(at: 4)
        XCTAssertFalse(open.isOpening)
        XCTAssertEqual(open.openingAmount, 1, accuracy: 1e-12)
        XCTAssertEqual(open.halfCycle, 1)
        XCTAssertFalse(PresenceRhythm.breath(at: 7.999).isOpening)

        let closed = PresenceRhythm.breath(at: 8)
        XCTAssertTrue(closed.isOpening)
        XCTAssertEqual(closed.openingAmount, 0, accuracy: 1e-12)
        XCTAssertEqual(closed.halfCycle, 2)
    }

    func testHapticsSkipLateOrMissedReversalsAndRecoverAtTheNextOne() {
        for fps in [30.0, 60.0] {
            let closing = PresenceRhythm.breath(at: 4 + 1 / fps)
            XCTAssertTrue(closing.beginsHapticPhase(after: 0))
            XCTAssertFalse(closing.beginsHapticPhase(after: 1))
        }

        XCTAssertFalse(PresenceRhythm.breath(at: 0).beginsHapticPhase(after: -1))
        XCTAssertTrue(PresenceRhythm.breath(at: 4.149).beginsHapticPhase(after: 0))
        XCTAssertFalse(PresenceRhythm.breath(at: 4.151).beginsHapticPhase(after: 0))
        XCTAssertFalse(PresenceRhythm.breath(at: 7.9).beginsHapticPhase(after: 0))
        let nextOpening = PresenceRhythm.breath(at: 8.01)
        XCTAssertFalse(nextOpening.beginsHapticPhase(after: 0))
        XCTAssertTrue(nextOpening.beginsHapticPhase(after: 1))
    }

    func testCycleRepeatsWhileReversalIdentityKeepsAdvancing() {
        for time in [0.0, 0.5, 2.1, 3.999, 4, 5.4, 7.999] {
            let a = PresenceRhythm.breath(at: time)
            let b = PresenceRhythm.breath(at: time + PresenceRhythm.breathPeriod)
            XCTAssertEqual(a.openingAmount, b.openingAmount, accuracy: 1e-12)
            XCTAssertEqual(a.isOpening, b.isOpening)
            XCTAssertEqual(b.halfCycle, a.halfCycle + 2)
        }
    }

    func testEachHalfActuallyMovesInItsReportedDirection() {
        var previous = PresenceRhythm.breath(at: 0).openingAmount
        for tick in 1...400 {
            let value = PresenceRhythm.breath(at: Double(tick) / 100).openingAmount
            XCTAssertGreaterThanOrEqual(value, previous)
            previous = value
        }
        for tick in 401...800 {
            let value = PresenceRhythm.breath(at: Double(tick) / 100).openingAmount
            XCTAssertLessThanOrEqual(value, previous)
            previous = value
        }
        // A two-second view must cover a meaningful portion of the artwork excursion.
        XCTAssertGreaterThan(PresenceRhythm.breath(at: 1).openingAmount, 0.10)
        XCTAssertGreaterThan(PresenceRhythm.breath(at: 2).openingAmount, 0.40)
    }

    func testLongForegroundTimeRemainsPeriodicAndFinite() {
        for origin in [28_800.0, 315_360_000, 1_000_000_000_000] {
            let sample = PresenceRhythm.breath(at: origin + 2)
            XCTAssertEqual(sample.openingAmount, 0.5, accuracy: 1e-12)
            XCTAssertTrue(sample.isOpening)
            XCTAssertTrue(sample.openingAmount.isFinite)
            XCTAssertGreaterThanOrEqual(sample.halfCycle, 0)
        }
        let extreme = PresenceRhythm.breath(at: .greatestFiniteMagnitude)
        XCTAssertTrue(extreme.openingAmount.isFinite)
        XCTAssertTrue((0...1).contains(extreme.openingAmount))
    }

    func testInvalidOrNegativeTimeUsesTheStableInitialSample() {
        let initial = PresenceRhythm.breath(at: 0)
        for invalid in [-1.0, -.infinity, .infinity, .nan] {
            XCTAssertEqual(PresenceRhythm.breath(at: invalid), initial)
        }
    }
}

extension PresenceRhythmTests {
    func testLayeredPetalsKeepFullTravelAndReverseWithTheHaptics() {
        var middle = Set<Double>()
        for slot in 0..<8 {
            for inner in [false, true] {
                let sample = { (t: Double) in PresenceRhythm.breath(at: t).petalAmount(slot: slot, inner: inner) }
                XCTAssertEqual(sample(0), 0)
                XCTAssertEqual(sample(4), 1)
                XCTAssertEqual(sample(8), 0)
                middle.insert(sample(2))
                for tick in 1...240 {
                    let a = Double(tick - 1) / 60
                    let b = Double(tick) / 60
                    XCTAssertGreaterThan(sample(b), sample(a))
                    XCTAssertLessThan(sample(b + 4), sample(a + 4))
                    XCTAssertLessThan(sample(b) - sample(a), 0.009)
                }
            }
        }
        XCTAssertGreaterThan(middle.count, 5)
    }

    func testTouchTravelLeavesJitterAndRapidRecrossingsSilent() {
        var stroke = StrokeTravel()
        stroke.begin(at: .zero, time: 1)
        for i in 1...16 {
            XCTAssertNil(stroke.accent(at: CGPoint(x: i % 2 == 0 ? 1.2 : -1.2, y: 0),
                                       time: 1 + Double(i)*0.05, stride: 21))
        }
        XCTAssertNotNil(stroke.accent(at: CGPoint(x: 25, y: 0), time: 2, stride: 21))
        XCTAssertNil(stroke.accent(at: CGPoint(x: 50, y: 0), time: 2.04, stride: 21))
        XCTAssertNotNil(stroke.accent(at: CGPoint(x: 76, y: 0), time: 2.19, stride: 21))
        XCTAssertFalse(stroke.permitsLift(at: 2.21))
        XCTAssertTrue(stroke.permitsLift(at: 2.45))
    }

    func testReleaseBeginsAtTheDeformedSurfaceAndDoesNotFollowACancel() {
        var finger = SurfaceContact()
        finger.begin(.zero, at: 0)
        finger.move(CGPoint(x: 50, y: 32), at: 0.45)
        let before = finger.sample(at: 0.51)
        finger.lift(at: 0.51, cancelled: false)
        XCTAssertEqual(finger.sample(at: 0.51).pressure, before.pressure, accuracy: 0.001)
        XCTAssertEqual(finger.sample(at: 0.51).drag, before.drag)
        XCTAssertLessThan(finger.sample(at: 2.5).pressure, 0.002)
        let previous = finger.ripple
        finger.begin(.zero, at: 3)
        finger.lift(at: 3.3, cancelled: true)
        XCTAssertEqual(finger.ripple, previous)
    }
}
