import Foundation
import XCTest
@testable import NowMindfulCore

final class CompanionSessionPolicyTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_000_000)

    func testSessionLastsEightHours() {
        XCTAssertEqual(CompanionSessionPolicy.endDate(startingAt: now).timeIntervalSince(now), 28_800)
    }

    func testExpirationBoundaryAndTerminatedActivitiesAreNotRecovered() {
        let sessions = [
            snapshot("expired", start: -100, end: 0),
            snapshot("dismissed", start: -50, end: 100, isLive: false),
            snapshot("valid", start: -10, end: 1)
        ]
        XCTAssertEqual(CompanionSessionPolicy.retainedSessionID(in: sessions, at: now), "valid")
        XCTAssertNil(CompanionSessionPolicy.retainedSessionID(in: Array(sessions.prefix(2)), at: now))
    }

    func testRecoveryKeepsNewestSessionAndBreaksTiesDeterministically() {
        let sessions = [snapshot("older", start: -100, end: 500),
                        snapshot("b", start: -10, end: 100),
                        snapshot("a", start: -10, end: 100)]
        XCTAssertEqual(CompanionSessionPolicy.retainedSessionID(in: sessions, at: now), "a")
        XCTAssertEqual(CompanionSessionPolicy.retainedSessionID(in: Array(sessions.reversed()), at: now), "a")
    }

    func testEmptyRecoveryDoesNotCreateASession() {
        XCTAssertNil(CompanionSessionPolicy.retainedSessionID(in: [], at: now))
    }

    private func snapshot(_ id: String, start: TimeInterval, end: TimeInterval, isLive: Bool = true) -> CompanionSessionSnapshot {
        CompanionSessionSnapshot(id: id, startedAt: now.addingTimeInterval(start),
                                 endsAt: now.addingTimeInterval(end), isLive: isLive)
    }
}
