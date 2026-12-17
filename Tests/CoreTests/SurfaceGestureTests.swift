import XCTest
import simd
@testable import NowMindfulCore

final class SurfaceGestureTests: XCTestCase {
    func testDragOnEitherAxisRemainsAnObjectGesture() {
        for end in [CGPoint(x: 149,y: 0), CGPoint(x: 0,y: 145)] {
            var touch = SurfaceGesture(at: .zero)
            XCTAssertTrue(touch.beginPause())
            touch.move(to: end)
            XCTAssertEqual(touch.result, .drag)
            XCTAssertFalse(touch.beginPause())
        }
        var tap = SurfaceGesture(at: .zero)
        tap.move(to: CGPoint(x: 1,y: 2))
        XCTAssertEqual(tap.result, .tap)
    }

    func testTurningIsCumulativeAndHasNoRestoringForce() {
        var pose = Orbit()
        let halfTurn = 300 * CGFloat.pi / 4.6
        pose.begin(.zero, at: 0)
        pose.move(CGPoint(x: halfTurn, y: 0), at: 1, diameter: 300)
        pose.release(at: 1.8, coasting: true)
        let back = pose.orientation(at: 900)
        XCTAssertEqual(abs(back.y),1,accuracy:0.0001)
        XCTAssertEqual(abs(back.w),0,accuracy:0.0001)
        var reopened = Orbit(pose.resting)
        reopened.begin(.zero, at: 901)
        reopened.move(CGPoint(x: halfTurn,y: 0), at: 902, diameter: 300)
        reopened.release(at: 902, coasting: false)
        XCTAssertEqual(abs(reopened.resting.w),1,accuracy:0.0001)
    }
}
