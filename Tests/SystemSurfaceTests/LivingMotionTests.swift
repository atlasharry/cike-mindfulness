import XCTest
import UIKit

/// Living-motion acceptance uses shipped UI and real monotonic waits.
/// The numeric gates reject trivial drift; only full-size native movie review
/// can accept first-second perceptibility, gesture feedback and motion quality.
@MainActor
final class LivingMotionTests: XCTestCase {
    private let app = XCUIApplication(bundleIdentifier: "com.local.cikemindfulness")
    private let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
    private let families = ["hands", "feet", "breath", "sound", "sight", "emotion"]

    override func setUpWithError() throws { continueAfterFailure = false }
    override func tearDownWithError() throws {
        if let testRun, testRun.failureCount > 0, app.state == .runningForeground {
            capture("living-failure-\(name)")
            attach(app.debugDescription, "living-failure-AX")
        }
        app.terminate()
    }

    /// Root can run only this case first for a short user-facing movie. The
    /// subsequent complete batch selects A-D and need not repeat this preflight.
    func test0EarlyBreathAndFamilySwitchReview() throws {
        mark("ACTION-launch-early-review", surface: "home", family: "initial")
        launch()
        for family in ["hands", "feet", "sound"] {
            let button = reachable("home.family.\(family)")
            mark("ACTION-review-family-press", surface: "home", family: family)
            button.tap()
            Thread.sleep(forTimeInterval: 0.8) // Real viewing time for each selected material.
            mark("ACTION-review-family-settled", surface: "home", family: family)
        }
        let breath = reachable("home.family.breath")
        mark("WINDOW-BEGIN", surface: "home", family: "breath")
        mark("ACTION-family-press", surface: "home", family: "breath")
        breath.tap()
        Thread.sleep(forTimeInterval: 0.8)
        mark("ACTION-review-family-settled", surface: "home", family: "breath")
        let cue = currentCue("home")
        try observeTwentySeconds(surface: "home", family: "breath")
        XCTAssertEqual(currentCue("home"), cue)
        mark("WINDOW-END", surface: "home", family: "breath")
        let start = require("home.start")
        mark("WINDOW-BEGIN", surface: "practice", family: "breath")
        mark("ACTION-enter", surface: "practice", family: "breath")
        start.tap(); require("session.close")
        try observeTwentySeconds(surface: "practice", family: "breath")
        XCTAssertEqual(currentCue("session"), cue)
        assertUntimed()
        mark("WINDOW-END", surface: "practice", family: "breath")
        mark("ACTION-exit", surface: "practice", family: "breath")
        require("session.end").tap(); require("home.start")
        XCTAssertEqual(historyIDs().count, 1)
    }

    func testErrorAlertPausesMotionAndKeepsTheManualFreezeChoice() throws {
        launch()
        reachable("home.family.breath").tap()
        let homeRegion = try artworkRegion(surface: "home")
        try assertMovingOverTwoSeconds(region: homeRegion, name: "alert-home-moving-before")
        try assertErrorBackdropFrozen(region: homeRegion, name: "alert-home-frozen")
        try assertMovingOverTwoSeconds(region: homeRegion, name: "alert-home-moving-after")

        require("home.start").tap()
        require("session.close")
        let cue = currentCue("practice")
        let region = try artworkRegion(surface: "practice")
        try assertMovingOverTwoSeconds(region: region, name: "alert-practice-moving-before")
        try assertErrorBackdropFrozen(region: region, name: "alert-practice-frozen")
        try assertMovingOverTwoSeconds(region: region, name: "alert-practice-moving-after")

        require("session.more").tap()
        require("session.toggleMotion").tap()
        try assertErrorBackdropFrozen(region: region, name: "alert-manually-frozen")
        Thread.sleep(forTimeInterval: 0.75)
        let a = try sample(region: region)
        Thread.sleep(forTimeInterval: 2)
        let b = try sample(region: region)
        XCTAssertEqual(changedBytes(a, b), 0)
        XCTAssertEqual(currentCue("practice"), cue)
        require("session.close").tap()
        XCTAssertEqual(historyIDs().count, 1)
    }

    private func assertErrorBackdropFrozen(region: CGRect, name: String) throws {
        XCUIDevice.shared.system.open(URL(string: "cikemindfulness://practice/missing-practice")!)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let confirm = springboard.alerts.buttons.matching(NSPredicate(format: "label IN %@", ["打开", "Open"])).firstMatch
        if confirm.waitForExistence(timeout: 2) { confirm.tap() }
        let alert = app.alerts["暂时无法打开"]
        XCTAssertTrue(alert.waitForExistence(timeout: 8))
        Thread.sleep(forTimeInterval: 0.75)
        let a = try sample(region: region, name: name, preserveScreenshot: true)
        Thread.sleep(forTimeInterval: 2)
        let b = try sample(region: region, name: name + "-later", preserveScreenshot: true)
        XCTAssertEqual(changedBytes(a, b), 0, "Artwork must pause while the error message is visible.")
        alert.buttons["好"].tap()
    }

    func testAHomeSixFamiliesTwentySecondWindows() throws {
        mark("ACTION-launch-home", surface: "home", family: "initial")
        launch()
        reachable("home.family.emotion").tap() // Every recorded selection changes family.
        for family in families {
            let button = reachable("home.family.\(family)")
            mark("WINDOW-BEGIN", surface: "home", family: family)
            mark("ACTION-family-press", surface: "home", family: family)
            button.tap()
            let cue = currentCue("home")
            try observeTwentySeconds(surface: "home", family: family)
            XCTAssertEqual(currentCue("home"), cue)
            assertUntimed()
            mark("WINDOW-END", surface: "home", family: family)
            XCTAssertTrue(reachable("home.family.\(family)").isSelected)
        }
        XCTAssertEqual(historyIDs().count, 0, "Watching and switching Home must not invent practice visits.")
    }

    func testBPracticeSixFamiliesTwentySecondWindows() throws {
        launch()
        for family in families {
            reachable("home.family.\(family)").tap()
            let cue = currentCue("home")
            let start = require("home.start")
            mark("WINDOW-BEGIN", surface: "practice", family: family)
            mark("ACTION-enter", surface: "practice", family: family)
            start.tap()
            require("session.close")
            XCTAssertEqual(currentCue("session"), cue)
            try observeTwentySeconds(surface: "practice", family: family)
            XCTAssertEqual(currentCue("session"), cue)
            assertUntimed()
            mark("WINDOW-END", surface: "practice", family: family)
            mark("ACTION-exit", surface: "practice", family: family)
            require("session.end").tap()
            require("home.start")
            XCTAssertEqual(currentCue("home"), cue)
        }
        XCTAssertEqual(historyIDs().count, 6, "Each actual practice presentation adds one opened visit, never a completion.")
    }

    func testCQuickSwitchesManualFreezeAndForegroundWake() throws {
        launch()
        let sequence = ["hands", "sound", "feet", "sight", "breath", "emotion", "hands", "breath"]
        var timing: [[String: Any]] = []
        for family in sequence {
            let control = reachable("home.family.\(family)")
            let begin = ProcessInfo.processInfo.systemUptime
            mark("ACTION-quick-family-press", surface: "home", family: family)
            control.tap()
            timing.append(["family": family, "begin_uptime": begin,
                           "returned_uptime": ProcessInfo.processInfo.systemUptime])
        }
        // The grid scrolls back to the selected invitation. Report actual interaction
        // times including the return to the grid, without assuming overlapping taps.
        attachJSON(timing, "living-quick-switch-actual-timing")
        XCTAssertTrue(reachable("home.family.breath").isSelected)
        for _ in 0..<5 where !element("home.title").isHittable { app.swipeDown() }
        let cue = currentCue("home")
        mark("ACTION-enter", surface: "practice", family: "breath")
        require("home.start").tap(); require("session.close")
        XCTAssertEqual(currentCue("session"), cue)

        require("session.more").tap()
        let freeze = require("session.toggleMotion")
        XCTAssertEqual(freeze.label, "让画面停一会儿")
        mark("ACTION-freeze", surface: "practice", family: "breath")
        freeze.tap()
        Thread.sleep(forTimeInterval: 0.75) // Let the native menu disappear; not animation time injection.
        let region = try artworkRegion(surface: "practice")
        let frozenA = try sample(region: region, name: "living-manual-frozen", preserveScreenshot: true)
        Thread.sleep(forTimeInterval: 2)
        let frozenB = try sample(region: region)
        XCTAssertEqual(changedBytes(frozenA, frozenB), 0, "Manual freeze must hold the actual artwork pixels.")

        require("session.more").tap(); require("session.toggleText").tap()
        require("session.showText")
        Thread.sleep(forTimeInterval: 0.3)
        let hiddenRegion = try artworkRegion(surface: "practice")
        let hiddenA = try sample(region: hiddenRegion)
        Thread.sleep(forTimeInterval: 2)
        let hiddenB = try sample(region: hiddenRegion)
        XCTAssertEqual(changedBytes(hiddenA, hiddenB), 0, "Hiding text must not wake manually frozen artwork.")
        require("session.showText").tap()
        XCTAssertEqual(currentCue("session"), cue)
        require("session.more").tap()
        let resume = require("session.toggleMotion")
        XCTAssertEqual(resume.label, "让画面继续")
        mark("ACTION-continue", surface: "practice", family: "breath")
        resume.tap()
        try assertMovingOverTwoSeconds(region: region, name: "living-manual-continued")

        mark("ACTION-background", surface: "practice", family: "breath")
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 5) || app.state == .runningBackgroundSuspended)
        Thread.sleep(forTimeInterval: 2)
        mark("ACTION-foreground", surface: "practice", family: "breath")
        app.activate(); require("session.close")
        try assertMovingOverTwoSeconds(region: region, name: "living-foreground-wake")
        XCTAssertEqual(currentCue("session"), cue)
        assertUntimed()
        mark("ACTION-exit", surface: "practice", family: "breath")
        require("session.close").tap(); require("home.start")
        XCTAssertEqual(historyIDs().count, 1, "Switching, freeze, text controls and background must preserve one visit.")
    }

    func testDRealReduceMotionGlobalMotionAndOptionalHapticsDefault() throws {
        launch(); tab("设置")
        let breathHaptics = reachable("settings.breathingHaptics")
        XCTAssertEqual(breathHaptics.value as? String, "0", "Breathing haptics must be independently opt-in.")
        XCTAssertEqual(require("settings.haptics").value as? String, "1")
        tapSwitch(breathHaptics)
        XCTAssertEqual(breathHaptics.value as? String, "1")
        XCTAssertEqual(element("settings.haptics").value as? String, "1")
        app.terminate(); launch(reset: false); tab("设置")
        let restored = reachable("settings.breathingHaptics")
        XCTAssertEqual(restored.value as? String, "1")
        tapSwitch(restored)
        XCTAssertEqual(restored.value as? String, "0")

        let reduceMotion = navigateToSystemReduceMotion()
        let original = try XCTUnwrap(reduceMotion.value as? String)
        defer {
            settings.activate()
            XCTAssertTrue(settings.wait(for: .runningForeground, timeout: 5))
            Thread.sleep(forTimeInterval: 1) // Actual OS app-switch/crossfade settlement.
            if reduceMotion.value as? String != original { tapSwitch(reduceMotion) }
            XCTAssertTrue(waitValue(reduceMotion, original))
            settings.terminate()
        }
        if reduceMotion.value as? String != "1" { tapSwitch(reduceMotion) }
        XCTAssertTrue(waitValue(reduceMotion, "1"))
        mark("OS-reduce-motion-on", surface: "practice", family: "emotion")
        capture("living-real-system-reduce-motion-on")
        app.activate(); tab("此刻")
        reachable("home.family.emotion").tap()
        let cue = currentCue("home")
        mark("ACTION-enter-reduced", surface: "practice", family: "emotion")
        require("home.start").tap(); require("session.close")
        let region = try artworkRegion(surface: "practice")
        let staticA = try sample(region: region, name: "living-reduced-static", preserveScreenshot: true)
        Thread.sleep(forTimeInterval: 2)
        let staticB = try sample(region: region)
        XCTAssertEqual(changedBytes(staticA, staticB), 0, "Real OS Reduce Motion must suppress cycling and wake effects.")

        settings.activate()
        XCTAssertTrue(settings.wait(for: .runningForeground, timeout: 5))
        Thread.sleep(forTimeInterval: 1) // Prevent a tap during the native app-switch transition.
        if reduceMotion.value as? String != "0" { tapSwitch(reduceMotion) }
        XCTAssertTrue(waitValue(reduceMotion, "0"))
        mark("OS-reduce-motion-off", surface: "practice", family: "emotion")
        app.activate(); require("session.close")
        try assertMovingOverTwoSeconds(region: region, name: "living-reduction-disabled")
        XCTAssertEqual(currentCue("session"), cue)
        assertUntimed()
        require("session.end").tap(); require("home.start")

        tab("设置"); let global = reachable("settings.motion")
        XCTAssertEqual(global.value as? String, "1")
        tapSwitch(global); XCTAssertEqual(global.value as? String, "0")
        tab("此刻")
        mark("ACTION-enter-global-static", surface: "practice", family: "emotion")
        require("home.start").tap(); require("session.close")
        let globalA = try sample(region: region, name: "living-global-static", preserveScreenshot: true)
        Thread.sleep(forTimeInterval: 2)
        let globalB = try sample(region: region)
        XCTAssertEqual(changedBytes(globalA, globalB), 0, "Global motion-off must not perform an entry wake.")
        require("session.close").tap(); require("home.start")
        XCTAssertEqual(historyIDs().count, 2)
    }

    private struct FrameSample {
        let bytes: [UInt8]
        let requestedCaptureAt: TimeInterval
        let completedCaptureAt: TimeInterval
    }
    private struct Difference {
        let changedPixelFraction: Double
        let meanAbsoluteRGB: Double
    }

    private func observeTwentySeconds(surface: String, family: String) throws {
        let region = try artworkRegion(surface: surface)
        let initial = try sample(region: region, name: "living-\(surface)-\(family)-reference", preserveScreenshot: true)
        let support = surface == "home" ? nil : require("session.support").label
        let origin = initial.completedCaptureAt
        var samples = [initial]
        // Actual monotonic deadlines. Screen RPC overhead is measured, not
        // relabeled as exact 0.25/0.5s samples; those frames come from the movie.
        for offset in [1.0, 2.0, 17.0, 18.5, 20.0] {
            let remaining = origin + offset - ProcessInfo.processInfo.systemUptime
            if remaining > 0 { Thread.sleep(forTimeInterval: remaining) }
            samples.append(try sample(region: region))
        }
        if let support { XCTAssertEqual(require("session.support").label, support) }
        let early = difference(samples[0], samples[2])
        let late = [difference(samples[3], samples[4]), difference(samples[4], samples[5]), difference(samples[3], samples[5])]
            .max { $0.changedPixelFraction < $1.changedPixelFraction }!
        attachJSON([
            "surface": surface, "family": family,
            "roi_native_pixels": [region.minX, region.minY, region.width, region.height],
            "capture_intervals": samples.map { ["request_seconds": $0.requestedCaptureAt - origin, "completed_seconds": $0.completedCaptureAt - origin] },
            "first_second_fraction": difference(samples[0], samples[1]).changedPixelFraction,
            "first_second_mean_absolute_rgb": difference(samples[0], samples[1]).meanAbsoluteRGB,
            "two_second_fraction": early.changedPixelFraction,
            "two_second_mean_absolute_rgb": early.meanAbsoluteRGB,
            "late_window_max_fraction": late.changedPixelFraction,
            "late_window_mean_absolute_rgb": late.meanAbsoluteRGB,
            "meaning": "Numeric gates are necessary evidence, not a perceptual acceptance verdict."
        ], "living-\(surface)-\(family)-metrics")
        assertMeaningful(early, message: "\(surface)/\(family) should show substantial ongoing movement within two actual seconds.")
        assertMeaningful(late, message: "\(surface)/\(family) must keep moving after its initial wake, through the twenty-second observation.")
        XCTAssertGreaterThanOrEqual(samples.last!.completedCaptureAt - origin, 20)
    }

    private func assertMovingOverTwoSeconds(region: CGRect, name: String) throws {
        let a = try sample(region: region, name: name, preserveScreenshot: true)
        Thread.sleep(forTimeInterval: 2)
        let b = try sample(region: region)
        let delta = difference(a, b)
        attachJSON(["fraction": delta.changedPixelFraction, "mean_absolute_rgb": delta.meanAbsoluteRGB,
                    "actual_seconds": b.completedCaptureAt - a.completedCaptureAt], "\(name)-metrics")
        assertMeaningful(delta, message: "Permitted artwork should visibly continue after its real UI action.")
    }
    private func assertMeaningful(_ value: Difference, message: String) {
        XCTAssertGreaterThanOrEqual(value.changedPixelFraction, 0.03, message)
        XCTAssertGreaterThanOrEqual(value.meanAbsoluteRGB, 1.5, message)
    }
    private func changedBytes(_ a: FrameSample, _ b: FrameSample) -> Int {
        XCTAssertEqual(a.bytes.count, b.bytes.count)
        return zip(a.bytes, b.bytes).reduce(0) { $0 + ($1.0 == $1.1 ? 0 : 1) }
    }
    private func difference(_ a: FrameSample, _ b: FrameSample) -> Difference {
        XCTAssertEqual(a.bytes.count, b.bytes.count)
        let count = min(a.bytes.count, b.bytes.count) / 4
        var changed = 0
        var absolute: Int64 = 0
        for p in 0..<count {
            let i = p * 4
            let red = abs(Int(a.bytes[i]) - Int(b.bytes[i]))
            let green = abs(Int(a.bytes[i + 1]) - Int(b.bytes[i + 1]))
            let blue = abs(Int(a.bytes[i + 2]) - Int(b.bytes[i + 2]))
            absolute += Int64(red + green + blue)
            if max(red, max(green, blue)) >= 8 { changed += 1 }
        }
        return Difference(changedPixelFraction: Double(changed) / Double(max(1, count)),
                          meanAbsoluteRGB: Double(absolute) / Double(max(1, count) * 3))
    }
    private func artworkRegion(surface: String) throws -> CGRect {
        let rectangle: CGRect
        if surface == "home" {
            let lake = require("home.lake").frame
            XCTAssertGreaterThan(lake.height, 100)
            // Only the lake surface, skiff and reflections move in this part of the
            // composition. Keep the static skyline and the home controls out.
            rectangle = CGRect(x: lake.minX + lake.width * 0.23, y: lake.minY + lake.height * 0.60,
                               width: lake.width * 0.52, height: lake.height * 0.27)
        } else {
            rectangle = app.instrumentBounds
            XCTAssertGreaterThan(rectangle.height, 100)
        }
        let image = try XCTUnwrap(XCUIScreen.main.screenshot().image.cgImage)
        let scale = CGFloat(image.width) / app.frame.width
        return rectangle.applying(CGAffineTransform(scaleX: scale, y: scale)).integral
    }
    private func sample(region: CGRect, name: String = "", preserveScreenshot: Bool = false) throws -> FrameSample {
        let requested = ProcessInfo.processInfo.systemUptime
        let screenshot = XCUIScreen.main.screenshot()
        let completed = ProcessInfo.processInfo.systemUptime
        if preserveScreenshot { attach(screenshot, name) }
        let cg = try XCTUnwrap(screenshot.image.cgImage)
        let cropped = try XCTUnwrap(cg.cropping(to: region))
        let context = try XCTUnwrap(CGContext(data: nil, width: cropped.width, height: cropped.height,
            bitsPerComponent: 8, bytesPerRow: cropped.width * 4, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(cropped, in: CGRect(x: 0, y: 0, width: cropped.width, height: cropped.height))
        let pointer = try XCTUnwrap(context.data).assumingMemoryBound(to: UInt8.self)
        return FrameSample(bytes: Array(UnsafeBufferPointer(start: pointer, count: cropped.width * cropped.height * 4)),
                           requestedCaptureAt: requested, completedCaptureAt: completed)
    }

    private func launch(reset: Bool = true) {
        app.launchArguments = ["--ui-testing", "--skip-onboarding", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        if reset { app.launchArguments.append("--reset-state") }
        app.launch(); require("home.start")
    }
    private func currentCue(_ surface: String) -> [String] {
        app.invitationSnapshot(onHome: surface == "home")
    }
    private func assertUntimed() {
        for id in ["session.pause", "session.progress", "session.completed", "session.done"] { XCTAssertFalse(element(id).exists) }
        let tree = app.debugDescription
        for word in ["倒计时", "剩余", "完成练习", "练习完成", "得分", "继续练习", "恢复练习"] { XCTAssertFalse(tree.contains(word)) }
        XCTAssertEqual(app.progressIndicators.count, 0)
        XCTAssertNil(tree.range(of: #"[0-9]+\s*(秒|分钟)|第\s*[0-9一二三四]+\s*步|[0-9]+\s*/\s*[0-9]+"#, options: .regularExpression))
    }
    private func historyIDs() -> [String] {
        tab("设置"); reachable("settings.history").tap(); require("history.content")
        return app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "history.open.")).allElementsBoundByIndex.map(\.identifier)
    }
    private func navigateToSystemReduceMotion() -> XCUIElement {
        settings.activate()
        XCTAssertTrue(settings.wait(for: .runningForeground, timeout: 5))
        Thread.sleep(forTimeInterval: 1) // The page can remain in AX while its app-switch is still animating.
        let control = settings.switches["REDUCE_MOTION"]
        for _ in 0..<5 {
            if control.exists { return control }
            if settings.buttons["MOTION_TITLE"].exists { settings.buttons["MOTION_TITLE"].tap(); continue }
            if settings.buttons["com.apple.settings.accessibility"].exists { settings.buttons["com.apple.settings.accessibility"].tap(); continue }
            let back = settings.navigationBars.buttons.matching(NSPredicate(format: "label IN %@", ["设置", "无障碍", "返回", "Settings", "Accessibility", "Back"])).firstMatch
            if back.exists { back.tap() } else { settings.terminate(); settings.launch() }
        }
        XCTAssertTrue(control.waitForExistence(timeout: 5)); return control
    }
    private func tapSwitch(_ value: XCUIElement) { value.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap() }
    private func waitValue(_ control: XCUIElement, _ value: String) -> Bool {
        XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: control)], timeout: 5) == .completed
    }
    private func tab(_ name: String) { let item = app.tabBars.buttons[name]; XCTAssertTrue(item.waitForExistence(timeout: 5)); item.tap() }
    private func element(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }
    @discardableResult private func require(_ id: String) -> XCUIElement {
        let value = element(id); XCTAssertTrue(value.waitForExistence(timeout: 8), "Missing \(id)"); return value
    }
    private func reachable(_ id: String) -> XCUIElement {
        let value = element(id)
        for _ in 0..<8 { if value.isHittable { return value }; app.swipeUp() }
        for _ in 0..<8 { if value.isHittable { return value }; app.swipeDown() }
        XCTAssertTrue(value.isHittable, "Not reachable: \(id)"); return value
    }
    private func mark(_ kind: String, surface: String, family: String) {
        let name = "LIVING-\(kind)-\(surface)-\(family)"
        XCTContext.runActivity(named: name) { activity in
            let metadata: [String: Any] = ["event": kind, "surface": surface, "family": family,
                "wall_utc": ISO8601DateFormatter().string(from: Date()), "uptime": ProcessInfo.processInfo.systemUptime]
            let text = String(data: try! JSONSerialization.data(withJSONObject: metadata, options: [.sortedKeys]), encoding: .utf8)!
            let attachment = XCTAttachment(string: text); attachment.name = name; attachment.lifetime = .keepAlways; activity.add(attachment)
        }
    }
    private func capture(_ name: String) { attach(XCUIScreen.main.screenshot(), name) }
    private func attach(_ screenshot: XCUIScreenshot, _ name: String) {
        let item = XCTAttachment(screenshot: screenshot); item.name = name; item.lifetime = .keepAlways; add(item)
    }
    private func attach(_ text: String, _ name: String) { let item = XCTAttachment(string: text); item.name = name; item.lifetime = .keepAlways; add(item) }
    private func attachJSON(_ value: Any, _ name: String) {
        let data = try! JSONSerialization.data(withJSONObject: value, options: [.sortedKeys])
        attach(String(data: data, encoding: .utf8)!, name)
    }
}

/// Shared by the native visual, motion and transition probes. Measure the actual
/// instrument rather than inferring it from the order of surrounding controls.
@MainActor
extension XCUIApplication {
    var instrumentBounds: CGRect {
        let target = descendants(matching: .any).matching(identifier: "session.touch").firstMatch
        XCTAssertTrue(target.waitForExistence(timeout: 5))
        let frame = target.frame
        let text = descendants(matching: .any).matching(identifier: "session.anchor").firstMatch
        XCTAssertTrue(self.frame.contains(frame), "VoiceOver must stay inside the screen: \(frame)")
        XCTAssertEqual(frame.width, frame.height, accuracy: 1, "The interaction frame must exclude the caption and water reflection.")
        let side = min(frame.width, frame.height)
        let square = CGRect(x: frame.midX - side / 2, y: frame.minY, width: side, height: side)
        XCTAssertTrue(self.frame.contains(square))
        if text.exists { XCTAssertLessThanOrEqual(square.maxY, text.frame.minY) }
        return square
    }

    func invitationSnapshot(onHome: Bool) -> [String] {
        func label(_ id: String) -> String {
            let target = descendants(matching: .any).matching(identifier: id).firstMatch
            XCTAssertTrue(target.waitForExistence(timeout: 8), "Missing \(id)")
            XCTAssertFalse(target.label.isEmpty)
            return target.label
        }
        if onHome { return [label("home.title"), label("home.anchor")] }
        let anchor = label("session.anchor")
        let navigation = navigationBars.containing(.button, identifier: "session.close").firstMatch
        XCTAssertTrue(navigation.exists)
        XCTAssertFalse(navigation.identifier.isEmpty)
        _ = label("session.support")
        return [navigation.identifier, anchor]
    }
}
