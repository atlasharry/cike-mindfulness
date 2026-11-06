import XCTest

/// Native layout evidence, deliberately separate from behavioral acceptance tests.
@MainActor
final class VisualCaptureTests: XCTestCase {
    private let app = XCUIApplication(bundleIdentifier: "com.local.cikemindfulness")

    func testCaptureNativeSurfaces() {
        app.launchArguments = ["--ui-testing", "--reset-state", "--skip-onboarding",
                               "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        XCTAssertTrue(element("home.start").waitForExistence(timeout: 10))
        capture("visual-home")
        for (name, id) in [("hands", "hands-contact"), ("feet", "feet-ground"),
                           ("sound", "sound-near"), ("sight", "sight-color"),
                           ("breath", "breath-place"), ("emotion", "emotion-name")] {
            app.open(URL(string: "cikemindfulness://practice/\(id)")!)
            XCTAssertTrue(element("session.close").waitForExistence(timeout: 10))
            capture("visual-practice-\(name)")
        }
        app.terminate()
        app.launch()
        app.tabBars.buttons["练习"].tap()
        XCTAssertTrue(element("practice.hands-contact").waitForExistence(timeout: 8))
        capture("visual-library")
        app.tabBars.buttons["设置"].tap()
        XCTAssertTrue(element("settings.appearance").waitForExistence(timeout: 8))
        capture("visual-settings")
        app.terminate()
        app.launch()
        XCTAssertTrue(element("home.start").waitForExistence(timeout: 8))
    }

    func testCaptureLargeTypeLayout() {
        app.launchArguments = ["--ui-testing", "--reset-state", "--skip-onboarding",
                               "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        XCTAssertTrue(element("home.start").waitForExistence(timeout: 10))
        capture("visual-large-home")
        app.open(URL(string: "cikemindfulness://practice/hands-contact")!)
        XCTAssertTrue(element("session.close").waitForExistence(timeout: 10))
        capture("visual-large-practice")
        let instruction = element("session.instruction")
        let pause = element("session.pause")
        XCTAssertLessThanOrEqual(instruction.frame.maxY, pause.frame.minY - 4,
                                "The complete current instruction must be visible above the fixed action at accessibility size.")
        XCTAssertTrue(element("session.close").isHittable)
        XCTAssertTrue(pause.isHittable)
        app.terminate()
    }

    /// The host runner sets system appearance to dark before this case.
    func testCaptureLightOverrideOnDarkSystem() {
        app.launchArguments = ["--ui-testing", "--reset-state", "--skip-onboarding",
                               "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        XCTAssertTrue(element("home.start").waitForExistence(timeout: 10))
        app.tabBars.buttons["设置"].tap()
        XCTAssertTrue(element("settings.appearance").waitForExistence(timeout: 8))
        element("settings.appearance").tap()
        app.buttons["浅色"].tap()
        capture("visual-light-override-settings")
        element("settings.evidence").tap()
        XCTAssertTrue(element("guide.evidence").waitForExistence(timeout: 8))
        capture("visual-light-override-sheet")
        element("sheet.done").tap()
        app.tabBars.buttons["此刻"].tap()
        capture("visual-light-override-home")
        app.terminate()
    }

    /// Separates a menu-dismissal transition from a persistent tint problem.
    func testCaptureSettledDarkOverrideOnLightSystem() {
        app.launchArguments = ["--ui-testing", "--reset-state", "--skip-onboarding",
                               "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        XCTAssertTrue(element("home.start").waitForExistence(timeout: 10))
        app.tabBars.buttons["设置"].tap()
        element("settings.appearance").tap()
        app.buttons["深色"].tap()
        Thread.sleep(forTimeInterval: 3)
        capture("visual-dark-override-settled")
        app.terminate()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    func testCaptureMotionEvidence() {
        captureMotion(practiceID: "breath-place", name: "petal")
    }

    func testCaptureFlowMotionEvidence() {
        captureMotion(practiceID: "emotion-name", name: "flow")
    }

    private func captureMotion(practiceID: String, name: String) {
        app.launchArguments = ["--ui-testing", "--reset-state", "--skip-onboarding",
                               "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.open(URL(string: "cikemindfulness://practice/\(practiceID)")!)
        XCTAssertTrue(element("session.close").waitForExistence(timeout: 10))
        capture("\(name)-motion-frame-a")
        Thread.sleep(forTimeInterval: 5)
        capture("\(name)-motion-frame-b")
        Thread.sleep(forTimeInterval: 4)
        app.terminate()
    }

    private func capture(_ name: String) {
        XCTContext.runActivity(named: name) { activity in
            let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            attachment.name = name
            attachment.lifetime = .keepAlways
            activity.add(attachment)
        }
    }
}
