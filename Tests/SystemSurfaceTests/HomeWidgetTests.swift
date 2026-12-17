import XCTest

/// Exercise only the native SpringBoard surface on an isolated simulator.
/// No edits to a physical Home Screen, no preferences injection.
@MainActor
final class HomeWidgetTests: XCTestCase {
    private let app = XCUIApplication(bundleIdentifier: "com.local.cikemindfulness")
    private let board = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private var widget: XCUIElement { board.icons["此刻正念"].firstMatch }
    private var change: XCUIElement { board.buttons["widget.next"].firstMatch }
    private var invitation: XCUIElement { board.staticTexts["widget.invitation"].firstMatch }

    override func setUpWithError() throws {
        continueAfterFailure = false
        #if !targetEnvironment(simulator)
        throw XCTSkip("System widget placement is simulator-only.")
        #endif
    }

    override func tearDownWithError() throws {
        if let testRun, testRun.failureCount > 0 { record("widget-failure") }
        app.terminate()
        XCUIDevice.shared.press(.home)
    }

    func testHomeScreenWidgetDisplaysAnInvitationAndChangesItWithoutLaunching() throws {
        app.launchArguments = ["--ui-testing", "--reset-state", "--skip-onboarding",
                               "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        XCTAssertTrue(app.buttons["home.start"].waitForExistence(timeout: 12))
        app.terminate()
        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 1.5)
        if board.staticTexts["滑动手指将字母拼成词以快速键入。"].exists {
            board.buttons["继续"].tap()
        }
        revealWidget()
        XCTAssertTrue(widget.exists && widget.isHittable)
        if widget.frame.width < 250 { try resize(medium: true) }
        try changeInvitation(size: "medium")
        let title = board.staticTexts["widget.title"].firstMatch.label
        invitation.tap()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 10), "The entire widget must link to the new invitation.")
        record("opened-practice")
        app.terminate()
        XCUIDevice.shared.press(.home)
        revealWidget()
        try resize(medium: false)
        try changeInvitation(size: "small")
    }

    private func revealWidget() {
        // SpringBoard can still report an off-page widget as hittable during
        // the Home transition. Wait for the physical page to settle first.
        Thread.sleep(forTimeInterval: 1.3)
        for _ in 0..<4 {
            if widget.exists, board.frame.contains(widget.frame), widget.isHittable { return }
            if widget.exists && widget.frame.midX < 0 { board.swipeRight() } else { board.swipeLeft() }
            Thread.sleep(forTimeInterval: 0.65)
        }
        XCTFail("The app's icon or widget must be visible before using its menu.")
    }

    private func resize(medium: Bool) throws {
        widget.coordinate(withNormalizedOffset: CGVector(dx: 0.42, dy: 0.47)).press(forDuration: 1.25)
        let allowed = medium ? ["中尺寸小组件", "Medium Widget"] : ["小型小组件", "Small Widget"]
        let option = board.buttons.matching(NSPredicate(format: "label IN %@", allowed)).firstMatch
        XCTAssertTrue(option.waitForExistence(timeout: 5))
        option.tap()
        let size = XCTNSPredicateExpectation(predicate: NSPredicate { [weak self] _, _ in
            guard let self, self.widget.exists else { return false }
            return medium ? self.widget.frame.width > 250 : (120...245).contains(self.widget.frame.width)
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [size], timeout: 10), .completed)
        Thread.sleep(forTimeInterval: 1)
    }

    private func changeInvitation(size: String) throws {
        XCTAssertTrue(change.waitForExistence(timeout: 10))
        XCTAssertTrue(invitation.waitForExistence(timeout: 8))
        record(size)
        let previous = invitation.label
        XCTAssertFalse(previous.isEmpty)
        change.tap()
        let changed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != %@ AND label != ''", previous), object: invitation)
        XCTAssertEqual(XCTWaiter.wait(for: [changed], timeout: 10), .completed)
        XCTAssertEqual(app.state, .notRunning)
        XCTAssertNotEqual(previous, invitation.label)
        record(size + "-changed")
    }

    private func record(_ name: String) {
        let capture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        capture.name = name
        capture.lifetime = .keepAlways
        add(capture)
        let tree = XCTAttachment(string: board.debugDescription)
        tree.name = name + "-AX"
        tree.lifetime = .keepAlways
        add(tree)
    }
}
