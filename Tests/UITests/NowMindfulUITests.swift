import XCTest

/// End-to-end checks against the native app, using its real content and clock.
/// Every test uses the app's isolated UI-test defaults suite.
@MainActor
final class NowMindfulUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication(bundleIdentifier: "com.local.cikemindfulness")
    }

    override func tearDownWithError() throws {
        if let testRun, testRun.failureCount > 0, app.state == .runningForeground {
            screenshot("failure-\(name)")
        }
        app.terminate()
        app = nil
    }

    func testOnboardingCanFinishWithoutOptionalSetupAndStaysFinished() {
        launch(skipOnboarding: false)
        let start = element("onboarding.start")
        reveal(start)
        screenshot("01-onboarding")
        start.tap()
        require("home.start")
        XCTAssertFalse(element("onboarding.start").exists)
        screenshot("02-home-after-onboarding")

        app.terminate()
        launch(reset: false, skipOnboarding: false)
        require("home.start")
        XCTAssertFalse(element("onboarding.start").exists, "Finishing onboarding must persist across a new process.")
    }

    func testFamilyFilterAndFavoritesPersistAcrossRelaunch() {
        launch()
        tab("练习")
        require("library.family").tap()
        require("library.family.hands").tap()
        let contact = require("practice.hands-contact")
        XCTAssertFalse(element("practice.feet-ground").exists, "A feet practice must not remain in the hands filter.")
        screenshot("03-library-hands")
        contact.tap()
        require("session.favorite").tap()
        XCTAssertEqual(element("session.favorite").value as? String, "已收藏")
        require("session.close").tap()

        app.terminate()
        launch(reset: false)
        tab("练习")
        require("library.favorites").tap()
        require("practice.hands-contact").tap()
        XCTAssertEqual(require("session.favorite").value as? String, "已收藏", "The favorite must survive a process restart.")
        screenshot("04-favorite-restored")
        require("session.favorite").tap()
        XCTAssertEqual(element("session.favorite").value as? String, "未收藏")
        require("session.close").tap()
        XCTAssertTrue(app.staticTexts["这里还没有练习"].waitForExistence(timeout: 5))
    }

    func testColdLaunchPracticeURLReachesRequestedPractice() {
        launch(skipOnboarding: false)
        XCTAssertTrue(element("onboarding.skip").exists)
        app.terminate()
        configureLaunch(reset: false, skipOnboarding: false)
        // The public XCTest API launches the app using its registered URL scheme.
        // This does not inject a route through test-only app code.
        app.open(URL(string: "cikemindfulness://practice/hands-contact")!)
        require("session.close")
        XCTAssertTrue(app.navigationBars["手心的接触"].exists)
        XCTAssertFalse(element("onboarding.start").exists)
        screenshot("05-cold-launch-practice-route")
        require("session.evidence").tap()
        require("session.sources")
        screenshot("05b-practice-specific-evidence")
        require("sheet.done").tap()
        require("session.close").tap()
        require("home.start")
    }

    func testWarmPracticeRouteDismissesOpenSheetBeforePresentingPractice() {
        launch()
        tab("设置")
        reveal(element("settings.privacy"))
        element("settings.privacy").tap()
        require("guide.privacy")
        openWarmURL("cikemindfulness://practice/hands-contact")
        require("session.close")
        XCTAssertTrue(app.navigationBars["手心的接触"].exists)
        XCTAssertFalse(element("guide.privacy").exists)
        require("session.close").tap()
        tab("此刻")
        require("home.start")
    }

    func testFirstOnboardingRouteWaitsForOnboardingDismissal() {
        launch(skipOnboarding: false)
        require("onboarding.skip")
        openWarmURL("cikemindfulness://practice/hands-contact")
        require("session.close")
        XCTAssertTrue(app.navigationBars["手心的接触"].exists)
        XCTAssertFalse(element("onboarding.skip").exists)
        require("session.close").tap()
        require("home.start")
        app.terminate()
        launch(reset: false, skipOnboarding: false)
        require("home.start")
        XCTAssertFalse(element("onboarding.skip").exists)
    }

    func testFallbackPracticeRouteResolvesWithHealthyCatalog() {
        launch()
        tab("练习")
        require("practice.hands-contact") // The full bundled catalog loaded.
        app.open(URL(string: "cikemindfulness://practice/sight-here")!)
        require("session.close")
        XCTAssertTrue(app.navigationBars["看看此刻"].exists)
        require("session.close").tap()
        tab("练习")
        require("practice.hands-contact")
    }

    func testRouteInterruptsPracticeWithoutLosingPartialRecord() {
        launch()
        app.open(URL(string: "cikemindfulness://practice/hands-contact")!)
        waitForElapsed(atLeast: 2, progress: require("session.progress"))
        require("session.evidence").tap()
        require("session.sources")
        openWarmURL("cikemindfulness://widget-guide")
        require("guide.widget")
        require("sheet.done").tap()
        tab("设置")
        reveal(element("settings.history"))
        element("settings.history").tap()
        let partialRecord = app.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS %@ AND label CONTAINS %@", "手心的接触", "停留片刻")
        ).firstMatch
        XCTAssertTrue(partialRecord.waitForExistence(timeout: 5), "A route interruption must retain elapsed practice as an incomplete record.")
    }

    func testManualPauseAndBackgroundDoNotCountAsPracticeTime() throws {
        launch()
        app.open(URL(string: "cikemindfulness://practice/hands-contact")!)
        let progress = require("session.progress")
        waitForElapsed(atLeast: 2, progress: progress)
        require("session.pause").tap()
        XCTAssertTrue(element("session.pause").label.contains("继续"))
        let manuallyPaused = try elapsed(progress)
        waitRealSeconds(3)
        XCTAssertEqual(try elapsed(progress), manuallyPaused, "Manual pause must freeze actual practice time.")
        screenshot("06-practice-manual-pause")

        element("session.pause").tap()
        waitForElapsed(atLeast: manuallyPaused + 1, progress: progress)
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 5) || app.state == .runningBackgroundSuspended)
        waitRealSeconds(4)
        app.activate()
        XCTAssertTrue(require("session.pause").label.contains("继续"), "Returning to the app requires an explicit resume.")
        let afterBackground = try elapsed(progress)
        waitRealSeconds(3)
        XCTAssertEqual(try elapsed(progress), afterBackground, "Foreground return must remain paused.")
        XCTAssertLessThan(afterBackground, manuallyPaused + 4, "The four seconds spent outside the app must not advance the clock.")
        screenshot("07-practice-returned-from-background")

        element("session.pause").tap()
        waitForElapsed(atLeast: afterBackground + 1, progress: progress)
        require("session.end").tap()
        require("home.start")
    }

    func testRealTwentySecondPracticeCompletesAndAppearsInHistory() {
        launch()
        app.open(URL(string: "cikemindfulness://practice/hands-move")!)
        require("session.close")
        XCTAssertTrue(app.navigationBars["一次小小的移动"].exists)
        // Wait for the shipped 20-second practice. There is no accelerated timer.
        XCTAssertTrue(element("session.completed").waitForExistence(timeout: 30))
        screenshot("08-practice-completed")
        require("session.done").tap()
        tab("设置")
        reveal(element("settings.history"))
        element("settings.history").tap()
        let completedRecord = app.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS %@ AND label CONTAINS %@", "一次小小的移动", "完整停留")
        ).firstMatch
        XCTAssertTrue(completedRecord.waitForExistence(timeout: 5), "A fully timed practice must be recorded as completed.")
        screenshot("09-history-after-real-completion")
    }

    func testEvidencePrivacySettingsAndCompanionAffordances() {
        launch()
        tab("设置")
        require("settings.haptics")
        reveal(element("settings.evidence"))
        element("settings.evidence").tap()
        require("guide.evidence")
        screenshot("10-evidence")
        require("sheet.done").tap()
        reveal(element("settings.privacy"))
        element("settings.privacy").tap()
        require("guide.privacy")
        screenshot("11-privacy")
        require("sheet.done").tap()

        tab("此刻")
        reveal(element("home.companion"))
        element("home.companion").tap()
        let start = element("companion.start")
        let end = element("companion.end")
        reveal(start.exists ? start : end)
        XCTAssertTrue(start.exists || end.exists, "Companion must expose the action appropriate to its native state.")
        if end.exists || !start.isEnabled { require("companion.status") }
        screenshot("12-companion-state")
        require("sheet.done").tap()
        reveal(element("home.widgetGuide"))
        element("home.widgetGuide").tap()
        require("guide.widget")
        screenshot("13-widget-placement-guide")
    }

    func testAccessibilityTextSizeKeepsCoreNavigationReachable() {
        launch(extraArguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        let start = require("home.start")
        reveal(start)
        XCTAssertTrue(start.isHittable)
        XCTAssertFalse(start.label.isEmpty)
        screenshot("14-home-accessibility-text-size")
        tab("练习")
        require("practice.hands-contact").tap()
        let pause = require("session.pause")
        XCTAssertTrue(pause.isHittable)
        XCTAssertTrue(pause.label.contains("暂停"))
        XCTAssertTrue(element("session.close").isHittable)
        screenshot("15-practice-accessibility-text-size")
    }

    func testAppearanceAndHapticsPreferencesSurviveRelaunch() {
        launch()
        tab("设置")
        let haptics = require("settings.haptics")
        XCTAssertEqual(haptics.value as? String, "0", "Haptic feedback is off by default.")
        // SwiftUI exposes this Form toggle as a combined label/control row.
        // Its midpoint is whitespace; the actual native switch is trailing.
        haptics.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        XCTAssertEqual(haptics.value as? String, "1")
        require("settings.appearance").tap()
        app.buttons["深色"].tap()
        screenshot("16-settings-dark-appearance")

        app.terminate()
        launch(reset: false)
        tab("设置")
        XCTAssertEqual(require("settings.haptics").value as? String, "1")
        let appearance = require("settings.appearance")
        let description = appearance.label + " " + (appearance.value as? String ?? "")
        XCTAssertTrue(description.contains("深色"), "The selected appearance must survive a process restart.")
        screenshot("17-settings-preferences-restored")
    }

    func testClearingHistoryPreservesFavorites() {
        launch()
        app.open(URL(string: "cikemindfulness://practice/hands-contact")!)
        require("session.favorite").tap()
        waitForElapsed(atLeast: 2, progress: require("session.progress"))
        require("session.end").tap()
        tab("设置")
        reveal(element("settings.history"))
        element("settings.history").tap()
        let partialRecord = app.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS %@ AND label CONTAINS %@", "手心的接触", "停留片刻")
        ).firstMatch
        XCTAssertTrue(partialRecord.waitForExistence(timeout: 5), "Ending early must not create a completed record.")
        require("sheet.done").tap()
        reveal(element("settings.clearHistory"))
        element("settings.clearHistory").tap()
        app.buttons["清空记录"].tap()
        // The form may preserve its scroll offset after confirming.
        app.swipeDown()
        reveal(element("settings.history"))
        element("settings.history").tap()
        XCTAssertTrue(app.staticTexts["留一点位置给此刻"].waitForExistence(timeout: 5))
        screenshot("18-history-cleared")
        require("sheet.done").tap()
        tab("练习")
        require("library.favorites").tap()
        require("practice.hands-contact").tap()
        XCTAssertEqual(require("session.favorite").value as? String, "已收藏", "Clearing history must preserve favorites.")
    }

    private func configureLaunch(reset: Bool, skipOnboarding: Bool, extraArguments: [String] = []) {
        app.launchArguments = ["--ui-testing", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        if reset { app.launchArguments.append("--reset-state") }
        if skipOnboarding { app.launchArguments.append("--skip-onboarding") }
        app.launchArguments += extraArguments
    }

    private func openWarmURL(_ string: String) {
        // XCUIApplication.open(_:) launches the app anew. A warm-route test must
        // send the URL through the system while retaining the existing process.
        XCUIDevice.shared.system.open(URL(string: string)!)
        let openLabel = NSPredicate(format: "label IN %@", ["打开", "Open"])
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let systemOpen = springboard.alerts.buttons.matching(openLabel).firstMatch
        if systemOpen.waitForExistence(timeout: 3) {
            systemOpen.tap()
        } else {
            let appOpen = app.alerts.buttons.matching(openLabel).firstMatch
            if appOpen.exists { appOpen.tap() }
        }
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 8))
    }

    private func launch(reset: Bool = true, skipOnboarding: Bool = true, extraArguments: [String] = []) {
        configureLaunch(reset: reset, skipOnboarding: skipOnboarding, extraArguments: extraArguments)
        app.launch()
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    @discardableResult
    private func require(_ identifier: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let result = element(identifier)
        XCTAssertTrue(result.waitForExistence(timeout: 8), "Missing native element: \(identifier)", file: file, line: line)
        return result
    }

    private func tab(_ title: String) {
        let button = app.tabBars.buttons[title]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        button.tap()
    }

    private func reveal(_ target: XCUIElement) {
        for _ in 0..<7 {
            if target.isHittable { return }
            app.swipeUp()
        }
        XCTAssertTrue(target.isHittable, "Element must remain reachable by scrolling: \(target.identifier)")
    }

    private func elapsed(_ progress: XCUIElement) throws -> Int {
        try XCTUnwrap(Int(progress.value as? String ?? ""), "Progress accessibility value must expose actual elapsed seconds.")
    }

    private func waitForElapsed(atLeast seconds: Int, progress: XCUIElement) {
        let predicate = NSPredicate { element, _ in
            guard let element = element as? XCUIElement, let value = element.value as? String, let elapsed = Int(value) else { return false }
            return elapsed >= seconds
        }
        let condition = XCTNSPredicateExpectation(predicate: predicate, object: progress)
        XCTAssertEqual(XCTWaiter.wait(for: [condition], timeout: 10), .completed)
    }

    private func waitRealSeconds(_ seconds: TimeInterval) {
        // Only timing behavior tests wait; ordinary navigation uses element predicates.
        Thread.sleep(forTimeInterval: seconds)
    }

    private func screenshot(_ name: String) {
        XCTContext.runActivity(named: name) { activity in
            let attachment = XCTAttachment(screenshot: app.screenshot())
            attachment.name = name
            attachment.lifetime = .keepAlways
            activity.add(attachment)
        }
    }
}
