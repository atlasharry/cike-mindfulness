import XCTest
import UIKit

/// Current ordinary-presentation/craft acceptance. The rejected Home-zoom
/// prototype remains documented in transition-qa-v2.md, not exercised as shipped.
@MainActor
final class TransitionCraftTests: XCTestCase {
    private let app = XCUIApplication(bundleIdentifier: "com.local.cikemindfulness")
    private let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")

    override func setUpWithError() throws { continueAfterFailure = false }
    override func tearDownWithError() throws {
        if let testRun, testRun.failureCount > 0, app.state == .runningForeground {
            capture("transition-failure-\(name)"); attach(app.debugDescription, "transition-failure-AX")
        }
        app.terminate()
    }

    func testAOrdinaryHomePetalFlowRestorationAndEntryComparison() {
        launch()
        chooseContact()
        let handCue = cue("home")
        capture("transition-A-recording-begin-home-petal")
        require("home.start").tap()
        assertCue(handCue); capture("transition-A-home-petal-presented")
        assertFooter()
        require("session.guidance").tap()
        require("session.guidance.content")
        let back = reachable("session.guidance.return")
        XCTAssertEqual(back.label, "收起引导")
        back.tap(); assertCue(handCue)
        require("session.end").tap(); require("home.start")
        XCTAssertEqual(cue("home"), handCue)
        capture("transition-A-home-petal-restored")
        require("home.start").tap(); assertCue(handCue)
        require("session.close").tap(); require("home.start")
        XCTAssertEqual(cue("home"), handCue)

        chooseFamily("sound")
        let soundCue = cue("home")
        capture("transition-A-home-flow-before")
        require("home.start").tap(); assertCue(soundCue)
        capture("transition-A-home-flow-presented")
        require("session.more").tap(); require("session.toggleText").tap()
        require("session.showText"); capture("transition-A-flow-text-hidden")
        require("session.showText").tap(); assertCue(soundCue)
        capture("transition-A-flow-text-restored")
        require("session.close").tap(); require("home.start")
        XCTAssertEqual(cue("home"), soundCue)
        capture("transition-A-home-flow-restored")

        tab("练习"); capture("transition-A-library-before-ordinary")
        require("practice.hands-contact").tap(); assertCue(handCue)
        capture("transition-A-library-ordinary-presented")
        require("session.close").tap(); require("practice.hands-contact")
        app.terminate()
        configure(reset: false)
        capture("transition-A-cold-url-before-ordinary")
        app.open(URL(string: "cikemindfulness://practice/hands-contact")!)
        assertCue(handCue); capture("transition-A-cold-url-ordinary-presented")
        require("session.close").tap(); require("home.start")
        XCTAssertEqual(historyIDs().count, 5, "Five actual presentations must produce exactly five opened visits.")
    }

    func testBOrdinaryQueuedDifferentAndSamePracticeURLsDismissNestedSheet() {
        launch(); chooseContact()
        let homeCue = cue("home")
        capture("transition-B-home-before")
        require("home.start").tap(); assertCue(homeCue)
        require("session.guidance").tap(); require("session.guidance.content")
        capture("transition-B-home-nested-guidance")
        warmURL("cikemindfulness://practice/sound-near")
        require("session.anchor")
        XCTAssertTrue(app.navigationBars["听见身边"].exists)
        XCTAssertFalse(element("session.guidance.content").exists)
        capture("transition-B-different-url-ordinary")
        require("session.close").tap(); require("home.start")
        XCTAssertEqual(cue("home"), homeCue)
        require("home.start").tap(); assertCue(homeCue)
        require("session.guidance").tap(); require("session.guidance.content")
        capture("transition-B-same-url-before")
        warmURL("cikemindfulness://practice/hands-contact")
        assertCue(homeCue)
        XCTAssertFalse(element("session.guidance.content").exists)
        capture("transition-B-same-url-ordinary")
        require("session.close").tap(); require("home.start")
        XCTAssertEqual(cue("home"), homeCue)
        XCTAssertEqual(historyIDs().count, 3, "Two Home presentations and one different-ID route open visits. Returning to the same ID must reuse its visit.")
    }

    func testCHiddenFavoriteAndFrozenStateSurviveGuidanceAndBackground() {
        launch(); chooseFamily("hands")
        let original = cue("home")
        require("home.start").tap(); assertCue(original)
        require("session.favorite").tap()
        require("session.more").tap(); require("session.toggleMotion").tap()
        require("session.more").tap(); require("session.toggleText").tap()
        require("session.showText")
        capture("craft-C-hidden-favorite-frozen-before-guidance")
        attach(app.debugDescription, "craft-C-hidden-before-guidance-AX")
        require("session.guidance").tap(); require("session.guidance.content")
        let back = reachable("session.guidance.return")
        XCTAssertEqual(back.label, "收起引导"); back.tap()
        require("session.showText")
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 5) || app.state == .runningBackgroundSuspended)
        app.activate(); require("session.showText")
        XCTAssertFalse(element("session.anchor").exists)
        XCTAssertEqual(require("session.favorite").value as? String, "已收藏")
        require("session.more").tap()
        XCTAssertEqual(require("session.toggleMotion").label, "让画面继续")
        require("session.toggleMotion").tap()
        require("session.showText").tap(); assertCue(original)
        capture("craft-C-same-visit-after-guidance-background")
        attach(app.debugDescription, "craft-C-after-guidance-background-AX")
        require("session.close").tap(); require("home.start")
        XCTAssertEqual(cue("home"), original)
        XCTAssertEqual(historyIDs().count, 1, "Guidance/background/visibility changes must not create another visit.")
    }

    func testDRealReduceMotionBeforeAndDuringOrdinaryCoverPreservesSession() {
        setReduceMotion(true)
        defer { setReduceMotion(false); settings.terminate() }
        launch(); chooseFamily("hands")
        let original = cue("home")
        capture("transition-D-reduce-motion-on-before-entry")
        require("home.start").tap(); assertCue(original)
        capture("transition-D-reduce-motion-on-presented")
        require("session.close").tap(); require("home.start")
        // A second ordinary cover begins with motion allowed. Live system
        // changes must preserve its local visit choices and record identity.
        setReduceMotion(false)
        app.activate(); require("home.start").tap(); assertCue(original)
        require("session.more").tap(); require("session.toggleText").tap()
        require("session.showText")
        capture("craft-D-ordinary-cover-text-hidden")
        setReduceMotion(true)
        app.activate(); require("session.showText")
        XCTAssertFalse(element("session.anchor").exists, "Live accessibility changes must preserve per-visit hidden text.")
        capture("transition-D-live-reduce-motion-on-same-session")
        setReduceMotion(false)
        app.activate(); require("session.showText")
        XCTAssertFalse(element("session.anchor").exists)
        require("session.showText").tap(); assertCue(original)
        capture("transition-D-live-reduce-motion-off-same-session")
        require("session.close").tap(); require("home.start")
        XCTAssertEqual(historyIDs().count, 2, "Two real Home presentations with live Reduce Motion changes must remain exactly two visits.")
    }

    func testECurrentSixFamiliesFollowingNativeSystemAppearance() {
        defer { setSystemAppearanceUI(dark: false); settings.terminate() }
        for (name, dark) in [("light", false), ("dark", true)] {
            setSystemAppearanceUI(dark: dark)
            launch()
            tab("设置")
            let preference = require("settings.appearance")
            XCTAssertTrue((preference.label + " " + (preference.value as? String ?? "")).contains("跟随系统"))
            tab("此刻")
            assertRenderedAppearance(dark: dark)
            for family in ["hands", "feet", "breath", "sound", "sight", "emotion"] {
                chooseFamily(family)
                let expected = cue("home")
                assertRenderedAppearance(dark: dark)
                capture("craft-\(name)-home-\(family)")
                require("home.start").tap(); assertCue(expected)
                assertFooter(); assertRenderedAppearance(dark: dark)
                capture("craft-\(name)-practice-\(family)")
                require("session.close").tap(); require("home.start")
                XCTAssertEqual(cue("home"), expected)
            }
            app.terminate()
        }
    }

    private func setSystemAppearanceUI(dark: Bool) {
        settings.activate()
        let name = dark ? "深色" : "浅色"
        let target = settings.buttons.matching(NSPredicate(format: "label ENDSWITH %@", "、" + name)).firstMatch
        if !target.waitForExistence(timeout: 1) {
            let row = settings.buttons["com.apple.settings.appearance"]
            if !row.exists { settings.terminate(); settings.launch() }
            XCTAssertTrue(settings.buttons["com.apple.settings.appearance"].waitForExistence(timeout: 5))
            settings.buttons["com.apple.settings.appearance"].tap()
        }
        XCTAssertTrue(target.waitForExistence(timeout: 5))
        // The native AX group includes a static phone preview. Tap its actual
        // radio control below the label, not the inert preview at the midpoint.
        target.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)).tap()
        let selected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "selected == true"), object: target)
        XCTAssertEqual(XCTWaiter.wait(for: [selected], timeout: 5), .completed)
        attach(settings.debugDescription, "craft-native-system-appearance-\(dark ? "dark" : "light")-AX")
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "craft-native-system-appearance-\(dark ? "dark" : "light")"; shot.lifetime = .keepAlways; add(shot)
    }

    private func assertRenderedAppearance(dark: Bool, file: StaticString = #filePath, line: UInt = #line) {
        guard let image = XCUIScreen.main.screenshot().image.cgImage,
              let sample = image.cropping(to: CGRect(x: 4, y: 430, width: 1, height: 1)) else {
            XCTFail("Native appearance sample unavailable", file: file, line: line); return
        }
        var pixel = [UInt8](repeating: 0, count: 4)
        pixel.withUnsafeMutableBytes { bytes in
            let context = CGContext(data: bytes.baseAddress, width: 1, height: 1,
                bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            context.draw(sample, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        }
        let brightness = Int(pixel[0]) + Int(pixel[1]) + Int(pixel[2])
        if dark { XCTAssertLessThan(brightness, 300, "Dark-labeled native capture must actually have a dark background: \(pixel)", file: file, line: line) }
        else { XCTAssertGreaterThan(brightness, 500, "Light-labeled native capture must actually have a light background: \(pixel)", file: file, line: line) }
    }

    private func configure(reset: Bool = true) {
        app.launchArguments = ["--ui-testing", "--skip-onboarding", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        if reset { app.launchArguments.append("--reset-state") }
    }
    private func launch() { configure(); app.launch(); require("home.start") }
    private func chooseFamily(_ family: String) { reachable("home.family.\(family)").tap(); require("home.anchor") }
    private func chooseContact() {
        // Start outside the hands family so a time-of-day suggestion from that
        // family cannot replace the hands-contact fixture with a remembered item.
        reachable("home.feeling.scattered").tap()
        chooseFamily("hands")
        XCTAssertEqual(require("home.title").label, "手心的接触")
    }
    private func cue(_ prefix: String) -> [String] { app.invitationSnapshot(onHome: prefix == "home") }
    private func assertCue(_ expected: [String], file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(cue("session"), expected, file: file, line: line)
    }
    private func assertFooter() {
        for id in ["session.guidance", "sound.choose", "session.hideText", "session.end"] {
            let button = require(id)
            XCTAssertTrue(button.isHittable)
            XCTAssertGreaterThanOrEqual(button.frame.height, 44)
            attach("\(id): \(button.frame)", "transition-footer-bounds-\(id.replacingOccurrences(of: ".", with: "-"))")
        }
    }
    private func historyIDs() -> [String] {
        tab("设置"); reachable("settings.history").tap(); require("history.content")
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "history.open."))
        let ids = rows.allElementsBoundByIndex.map(\.identifier)
        attach(app.debugDescription, "transition-history-AX")
        capture("transition-history-\(name)")
        return ids
    }
    private func warmURL(_ string: String) {
        XCUIDevice.shared.system.open(URL(string: string)!)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let button = springboard.alerts.buttons.matching(NSPredicate(format: "label IN %@", ["打开", "Open"])).firstMatch
        if button.waitForExistence(timeout: 2) { button.tap() }
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 8))
    }
    private func setReduceMotion(_ enabled: Bool) {
        settings.activate()
        let toggle = settings.switches["REDUCE_MOTION"]
        if !toggle.waitForExistence(timeout: 1) {
            let accessibility = settings.buttons["com.apple.settings.accessibility"]
            if !accessibility.exists { settings.terminate(); settings.launch() }
            XCTAssertTrue(settings.buttons["com.apple.settings.accessibility"].waitForExistence(timeout: 5))
            settings.buttons["com.apple.settings.accessibility"].tap()
            XCTAssertTrue(settings.buttons["MOTION_TITLE"].waitForExistence(timeout: 5))
            settings.buttons["MOTION_TITLE"].tap()
        }
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        let expected = enabled ? "1" : "0"
        if toggle.value as? String != expected {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        }
        let changed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", expected), object: toggle)
        XCTAssertEqual(XCTWaiter.wait(for: [changed], timeout: 4), .completed)
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "transition-system-reduce-motion-\(expected)"; shot.lifetime = .keepAlways; add(shot)
    }
    private func tab(_ title: String) { let item = app.tabBars.buttons[title]; XCTAssertTrue(item.waitForExistence(timeout: 5)); item.tap() }
    private func element(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }
    @discardableResult private func require(_ id: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let result = element(id)
        XCTAssertTrue(result.waitForExistence(timeout: 8), "Missing native element: \(id)", file: file, line: line)
        return result
    }
    private func reachable(_ id: String) -> XCUIElement {
        let result = element(id)
        for _ in 0..<8 { if result.isHittable { return result }; app.swipeUp() }
        for _ in 0..<8 { if result.isHittable { return result }; app.swipeDown() }
        XCTAssertTrue(result.isHittable, "Not reachable: \(id)"); return result
    }
    private func capture(_ name: String) {
        XCTContext.runActivity(named: name) { activity in
            let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            shot.name = name; shot.lifetime = .keepAlways; activity.add(shot)
        }
    }
    private func attach(_ text: String, _ name: String) { let data = XCTAttachment(string: text); data.name = name; data.lifetime = .keepAlways; add(data) }
}
