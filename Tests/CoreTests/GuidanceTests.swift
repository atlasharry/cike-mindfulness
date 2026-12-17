import XCTest
@testable import NowMindfulCore

final class GuidanceTests: XCTestCase {
    func testAllScriptsStayAtBothEdgesAndCanBeReplayed() throws {
        for practice in try PracticeCatalog.load().practices + PracticeCatalog.fallback.practices {
            var guide = Guidance(practice: practice)
            guide.back()
            guide.go(to: Int.max)
            XCTAssertTrue(guide.isFirst)
            XCTAssertEqual(guide.current.text, practice.anchorText)
            XCTAssertTrue(guide.current.spoken.contains(practice.supportText))
            for step in practice.steps {
                guide.advance()
                XCTAssertEqual(guide.current.spoken, step.text)
            }
            guide.advance()
            XCTAssertTrue(guide.isLast)
            guide.advance()
            XCTAssertEqual(guide.current.text, practice.closing)
            guide.back()
            XCTAssertEqual(guide.current.text, practice.steps.last?.text)
            guide.restart()
            XCTAssertTrue(guide.isFirst)
        }
    }
}
