import XCTest

/// Record on an isolated simulator. No synthetic history or clock overrides
/// enter the app installed on the preview device.
@MainActor
final class ReturnJourneyTests: XCTestCase {
    let app = XCUIApplication(bundleIdentifier: "com.local.cikemindfulness")
    let board = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    override func setUpWithError() throws {
        continueAfterFailure = false
        app.launchArguments = ["--ui-testing","--skip-onboarding","-AppleLanguages","(zh-Hans)","-AppleLocale","zh_CN"]
    }

    override func tearDownWithError() throws {
        if testRun?.failureCount ?? 0 > 0 {
            frame("interrupted")
            let state = XCTAttachment(string: app.debugDescription)
            state.name="tree"
            state.lifetime = .keepAlways
            add(state)
        }
        app.terminate()
    }

    func testExploreAndReturn() {
        app.launchArguments.append("--reset-state")
        app.launch()
        _ = item("home.start")
        frame("now")
        item("home.choose").tap()
        item("home.feeling.tense").tap()
        frame("choices")
        item("home.family.breath").tap()
        let title = item("home.title").label
        frame("flower")
        let art = item("home.lake")
        for index in 1...2 {
            turn(art, 0.18,0.5,0.86,0.5)
            Thread.sleep(forTimeInterval: 1.25)
            frame("turn-\(index)")
            XCTAssertEqual(item("home.title").label,title)
        }
        item("home.start").tap()
        let field = item("session.touch")
        frame("breath")
        turn(field,0.5,0.39,0.56,0.62)
        Thread.sleep(forTimeInterval: 1.05)
        frame("inclined")
        item("session.pause").tap()
        frame("paused")
        item("session.pause").tap()
        item("session.close").tap()
        tab("练习")
        frame("scenes")
        item("library.occasion.meal").tap()
        frame("meal")
        item("practice.sight-meal").tap()
        frame("tea")
        item("session.close").tap()
        item("library.reset").tap()
        item("library.occasion.exercise").tap()
        frame("exercise")
        item("practice.emotion-exercise").tap()
        frame("aqua")
        item("session.close").tap()
        item("library.reset").tap()
        app.swipeUp()
        frame("later")
        tab("静坐")
        frame("sit")
        item("sit.start").tap()
        frame("pond")
        turn(item("sit.art"),0.36,0.55,0.71,0.62)
        item("sit.exit").tap()
        tab("我的")
        frame("personal")
        app.segmentedControls.buttons["日"].tap()
        frame("actual-day")
        item("journal.settings").tap()
        frame("settings")
        item("settings.guideVoice").tap()
        frame("voices")
        app.buttons["温和男声"].tap()
        app.swipeUp()
        frame("feedback")
        tab("此刻")
        item("home.companion").tap()
        frame("companion")
        item("sheet.done").tap()
        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 1.1)
        board.coordinate(withNormalizedOffset: .init(dx:0.15,dy:0.006)).press(
            forDuration:0.12, thenDragTo:board.coordinate(withNormalizedOffset: .init(dx:0.16,dy:0.86)))
        frame("lock")
        let target=board.descendants(matching:.any).matching(NSPredicate(format:"label CONTAINS %@", "回到正念")).firstMatch
        if target.exists {
            target.tap()
            if app.wait(for: .runningForeground, timeout:5) { frame("returned") }
        }
        app.activate()
    }

    func testJournalWithLocalHistory() {
        app.launch()
        tab("我的")
        frame("week")
        app.segmentedControls.buttons["日"].tap()
        frame("day")
        app.segmentedControls.buttons["月"].tap()
        frame("month")
        item("journal.date.8").tap()
        frame("selected")
        item("journal.openDay").tap()
        frame("detail")
        app.segmentedControls.buttons["周"].tap()
        app.swipeUp()
        frame("hours")
        item("journal.heat.15").tap()
        frame("picked")
        app.swipeDown()
        item("journal.settings").tap()
        item("settings.appearance").tap()
        app.buttons["深色"].tap()
        tab("练习")
        frame("library-night")
        tab("此刻")
        frame("now-night")
        tab("静坐")
        frame("sit-night")
    }

    private func tab(_ title: String) {
        let btn=app.tabBars.buttons[title]
        XCTAssertTrue(btn.waitForExistence(timeout:5),title)
        btn.tap()
    }
    private func item(_ name: String) -> XCUIElement {
        let it=app.descendants(matching:.any).matching(identifier:name).firstMatch
        XCTAssertTrue(it.exists || it.waitForExistence(timeout:5), name)
        return it
    }
    private func turn(_ it: XCUIElement, _ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat) {
        print("JOURNEY pressing \(Date().timeIntervalSince1970)")
        it.coordinate(withNormalizedOffset: .init(dx:x1,dy:y1)).press(forDuration:0.08,
              thenDragTo: it.coordinate(withNormalizedOffset: .init(dx:x2,dy:y2)),
              withVelocity: XCUIGestureVelocity(rawValue: 140), thenHoldForDuration: 0.16)
        print("JOURNEY lifted \(Date().timeIntervalSince1970)")
    }
    private func frame(_ name: String) {
        Thread.sleep(forTimeInterval: 0.88)
        let shot=XCTAttachment(screenshot:XCUIScreen.main.screenshot())
        shot.name=name
        shot.lifetime = .keepAlways
        add(shot)
        print("JOURNEY \(name) \(Date().timeIntervalSince1970)")
    }
}
