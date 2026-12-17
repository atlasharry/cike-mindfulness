import XCTest

/// Real-time walkthrough for design review on iPhone. The application uses
/// the same duration and graphics as a normal launch, with separate local data.
@MainActor
final class PracticeJourneyTests: XCTestCase {
    private let app = XCUIApplication(bundleIdentifier: "com.local.cikemindfulness")

    override func setUpWithError() throws {
        continueAfterFailure = false
        app.launchArguments = ["--ui-testing", "--reset-state", "-AppleLanguages", "(zh-Hans)",
                               "-AppleLocale", "zh_CN", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL"]
    }

    override func tearDownWithError() throws {
        if testRun?.failureCount ?? 0 > 0 {
            capture("interrupted")
            let tree = XCTAttachment(string: app.debugDescription)
            tree.name = "interface-tree"
            tree.lifetime = .keepAlways
            add(tree)
        }
        app.terminate()
    }

    func testInvitationAndPetals() {
        app.launch()
        _ = element("onboarding.touch")
        capture("welcome")
        element("onboarding.touch").tap()
        capture("first-touch")
        element("onboarding.start").tap()
        XCTAssertEqual(element("home.duration").value as? String, "1 分钟")
        capture("home")
        element("home.lake").press(forDuration: 0.86)
        element("home.lake").swipeLeft()
        element("home.choose").tap()
        capture("choices")
        element("home.feeling.tense").tap()
        element("home.family.breath").tap()
        capture("breath-home")
        element("home.duration").tap()
        capture("duration")
        element("duration.apply").tap()
        let begin = ProcessInfo.processInfo.systemUptime
        element("home.start").tap()
        let cue = element("session.anchor").label
        capture("opening")
        let instrument = element("session.touch")
        instrument.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.51))
            .press(forDuration: 0.7, thenDragTo: instrument.coordinate(withNormalizedOffset: CGVector(dx: 0.80, dy: 0.42)),
                   withVelocity: .slow, thenHoldForDuration: 0.3)
        Thread.sleep(forTimeInterval: 8.5)
        capture("first-petal")
        element("session.pause").tap()
        XCTAssertEqual(element("session.pause").label, "继续练习")
        capture("pause")
        element("session.pause").tap()
        Thread.sleep(forTimeInterval: 13.0)
        capture("middle")
        XCTAssertEqual(element("session.anchor").label, cue)
        element("session.hideText").tap()
        Thread.sleep(forTimeInterval: 4)
        capture("unfold")
        element("session.showText").tap()
        Thread.sleep(forTimeInterval: 12.5)
        capture("last-petal")
        XCTAssertTrue(item("session.closing").waitForExistence(timeout: 25))
        XCTAssertGreaterThanOrEqual(ProcessInfo.processInfo.systemUptime - begin, 60)
        capture("closing")
        element("session.again").tap()
        XCTAssertEqual(element("session.anchor").label, cue)
        element("session.close").tap()
        element("home.history").tap()
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "history.open.")).count, 1)
    }

    func testWaterAndQuietScenes() {
        app.launchArguments.append("--skip-onboarding")
        app.launch()
        _ = element("home.start")
        app.tabBars.buttons["练习"].tap()
        capture("library")
        element("library.occasion.waiting").tap()
        capture("waiting")
        element("library.occasion.afterMeeting").tap()
        element("library.occasion.meal").tap()
        capture("meal")
        element("practice.sight-meal").tap()
        _ = element("session.anchor")
        capture("meal-opening")
        Thread.sleep(forTimeInterval: 2.1)
        element("session.close").tap()
        app.tabBars.buttons["静坐"].tap()
        capture("sitting")
        for sound in ["rain", "shore", "forest"] {
            element("sit.sound." + sound).tap()
            Thread.sleep(forTimeInterval: 1.2)
            capture(sound)
        }
        app.tabBars.buttons["设置"].tap()
        capture("settings")
        element("settings.appearance").tap()
        app.buttons["深色"].tap()
        app.tabBars.buttons["此刻"].tap()
        capture("night")
        element("home.duration").tap()
        element("duration.30").tap()
        element("duration.current").tap()
        capture("water-selection")
        element("duration.apply").tap()
        element("home.start").tap()
        _ = element("session.anchor")
        capture("stream")
        Thread.sleep(forTimeInterval: 10)
        capture("passing")
        element("session.duration").tap()
        element("duration.0").tap()
        element("duration.apply").tap()
        _ = element("session.anchor")
        XCTAssertFalse(item("session.pause").exists)
        capture("free")
        element("session.close").tap()
    }

    /// Exercise the actual gesture surfaces at a deliberate, human pace.
    /// The device supplies the entire animation, including the release.
    func testReliefInteraction() {
        app.launch()
        let welcome = element("onboarding.touch")
        Thread.sleep(forTimeInterval: 1.55)
        capture("welcome")
        glide(welcome, from: .init(dx: 0.40, dy: 0.45), to: .init(dx: 0.65, dy: 0.58))
        capture("touched")
        Thread.sleep(forTimeInterval: 1.4)
        element("onboarding.start").tap()
        _ = element("home.start")
        capture("home")
        element("home.choose").tap()
        element("home.feeling.tense").tap()
        capture("choices")
        element("home.family.breath").tap()
        let title = element("home.title").label
        let study = element("home.lake")
        capture("home-flower")
        glide(study, from: .init(dx: 0.38, dy: 0.62), to: .init(dx: 0.67, dy: 0.43))
        XCTAssertEqual(element("home.title").label, title)
        capture("home-release")
        Thread.sleep(forTimeInterval: 0.82)
        element("home.start").tap()
        let touch = element("session.touch")
        capture("practice")
        Thread.sleep(forTimeInterval: 2.35)
        capture("bloom")
        glide(touch, from: .init(dx: 0.54, dy: 0.36), to: .init(dx: 0.32, dy: 0.55))
        capture("after")
        Thread.sleep(forTimeInterval: 2.1)
        capture("landing")
        element("session.hideText").tap()
        let focus = element("session.touch")
        capture("focus")
        focus.coordinate(withNormalizedOffset: .init(dx: 0.36, dy: 0.64)).tap()
        Thread.sleep(forTimeInterval: 2.4)
        element("session.showText").tap()
        element("session.pause").tap()
        capture("paused")
        element("session.pause").tap()
        element("session.close").tap()
        app.tabBars.buttons["练习"].tap()
        capture("library")
        element("practice.feet-ground").tap()
        let stones = element("session.touch")
        capture("balance")
        glide(stones, from: .init(dx: 0.48, dy: 0.30), to: .init(dx: 0.62, dy: 0.58))
        capture("stones")
        Thread.sleep(forTimeInterval: 1.4)
        element("session.close").tap()
        for (id, motif) in [("hands-contact","hands"), ("sound-near","sound"),
                            ("sight-color","sight"), ("emotion-name","emotion")] {
            element("practice." + id).tap()
            let art = element("session.touch")
            Thread.sleep(forTimeInterval: 1.36)
            capture(motif)
            glide(art, from: .init(dx: 0.42, dy: 0.55), to: .init(dx: 0.65, dy: 0.38))
            Thread.sleep(forTimeInterval: 1.86)
            capture(motif + "-relaxed")
            element("session.close").tap()
        }
        app.tabBars.buttons["静坐"].tap()
        Thread.sleep(forTimeInterval: 1.6)
        capture("pool")
        element("sit.start").tap()
        let water = element("sit.art")
        capture("sitting")
        glide(water, from: .init(dx: 0.33, dy: 0.55), to: .init(dx: 0.68, dy: 0.61))
        XCTAssertTrue(element("sit.pause").isHittable, "A drag must not hide controls")
        capture("water-lift")
        element("sit.exit").tap()
        for sound in ["rain", "shore", "forest"] {
            element("sit.sound." + sound).tap()
            Thread.sleep(forTimeInterval: 5.8)
            capture(sound)
        }
        app.tabBars.buttons["设置"].tap()
        capture("touch-settings")
        element("settings.touchStrength").tap()
        capture("strengths")
        app.buttons["清晰"].tap()
        element("settings.appearance").tap()
        app.buttons["深色"].tap()
        app.tabBars.buttons["此刻"].tap()
        capture("night")
        element("home.duration").tap()
        element("duration.current").tap()
        capture("duration")
        element("duration.apply").tap()
        element("home.start").tap()
        let moon = element("session.touch")
        Thread.sleep(forTimeInterval: 2.1)
        capture("night-practice")
        glide(moon, from: .init(dx: 0.33, dy: 0.51), to: .init(dx: 0.68, dy: 0.56))
        capture("night-lift")
        Thread.sleep(forTimeInterval: 2.85)
        capture("night-open")
        element("session.close").tap()
    }

    private func glide(_ art: XCUIElement, from: CGVector, to: CGVector) {
        print("JOURNEY pressing \(Date().timeIntervalSince1970)")
        art.coordinate(withNormalizedOffset: from)
            .press(forDuration: 0.69, thenDragTo: art.coordinate(withNormalizedOffset: to),
                   withVelocity: XCUIGestureVelocity(rawValue: 79), thenHoldForDuration: 0.51)
        print("JOURNEY lifted \(Date().timeIntervalSince1970)")
    }

    private func item(_ name: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: name).firstMatch
    }
    private func element(_ name: String) -> XCUIElement {
        let element = item(name)
        XCTAssertTrue(element.exists || element.waitForExistence(timeout: 5), name)
        return element
    }
    private func capture(_ name: String) {
        Thread.sleep(forTimeInterval: 0.75)
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
        print("JOURNEY \(name) \(Date().timeIntervalSince1970)")
    }
}
