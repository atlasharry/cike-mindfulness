import XCTest
import UIKit

/// Small-phone native layout evidence. Production is not adjusted by this suite.
@MainActor
final class VisualCaptureTests: XCTestCase {
    private let app = XCUIApplication(bundleIdentifier: "com.local.cikemindfulness")
    private var capturePrefix = "small"
    private var originalAppearance = XCUIDevice.Appearance.unspecified

    override func setUpWithError() throws {
        continueAfterFailure = false
        originalAppearance = XCUIDevice.shared.appearance
    }

    override func tearDownWithError() throws {
        if let testRun, testRun.failureCount > 0, app.state == .runningForeground {
            capture("failure")
            attach(app.debugDescription, "failure-AX")
        }
        app.terminate()
        XCUIDevice.shared.orientation = .portrait
        XCUIDevice.shared.appearance = originalAppearance
    }

    func testAPortraitStandardLight() { audit(landscape: false, largeType: false, dark: false) }
    func testBPortraitStandardDark() { audit(landscape: false, largeType: false, dark: true) }
    func testCLandscapeStandardLight() { audit(landscape: true, largeType: false, dark: false) }
    func testDLandscapeStandardDark() { audit(landscape: true, largeType: false, dark: true) }
    func testEPortraitMaximumTypeLight() { audit(landscape: false, largeType: true, dark: false) }
    func testFPortraitMaximumTypeDark() { audit(landscape: false, largeType: true, dark: true) }
    func testGLandscapeMaximumTypeLight() { audit(landscape: true, largeType: true, dark: false) }
    func testHLandscapeMaximumTypeDark() { audit(landscape: true, largeType: true, dark: true) }

    func testNMaximumTypeKeepsTransportLabelsIntactAndExitAtReadingSize() {
        XCUIDevice.shared.orientation = .portrait
        capturePrefix = "largest-transport"
        app.launchArguments = ["--ui-testing", "--reset-state", "--skip-onboarding",
                               "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.open(URL(string: "cikemindfulness://practice/breath-place")!)
        let anchor = require("session.anchor").label
        let exit = require("session.end")
        XCTAssertTrue(exit.isHittable)
        XCTAssertGreaterThan(exit.frame.height, 50, "The exit must grow beyond its normal 44-point hit area.")
        XCTAssertLessThanOrEqual(exit.frame.maxX, app.frame.width)
        capture("reading")
        let next = reachable("session.next")
        let previous = require("session.previous")
        let listen = require("session.listen")
        let info = [previous, next, listen, exit].map { "\($0.identifier) \($0.label) \($0.frame)" }
        attach(info.joined(separator: "\n"), "bounds")
        for item in [previous, next] {
            XCTAssertLessThan(item.frame.height, exit.frame.height * 1.5, "A cue button wrapped to a second line.")
            XCTAssertGreaterThanOrEqual(item.frame.minX, 0)
            XCTAssertLessThanOrEqual(item.frame.maxX, app.frame.width)
        }
        XCTAssertFalse(next.frame.intersects(previous.frame))
        revealBottom(next, before: exit.frame.minY - 2)
        capture("transport")
        next.tap()
        XCTAssertNotEqual(require("session.anchor").label, anchor)
        XCTAssertTrue(exit.isHittable)
        dismissPractice("session.end")
        tab("静坐")
        reachable("sit.start").tap()
        let sitEnd = require("sit.end")
        XCTAssertTrue(sitEnd.isHittable)
        XCTAssertGreaterThan(sitEnd.frame.height, 70)
        XCTAssertLessThanOrEqual(sitEnd.frame.maxX, app.frame.width)
        capture("quiet-exit")
        sitEnd.tap()
        XCTAssertTrue(require("sit.start").isHittable)
    }

    func testIStandardFooterAndEffectiveMotionMenu() {
        capturePrefix = "portrait-standard-motion-availability"
        XCUIDevice.shared.orientation = .portrait
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        let originalReducedMotion = systemReduceMotion(settings, setTo: false)
        defer {
            _ = systemReduceMotion(settings, setTo: originalReducedMotion)
            settings.terminate()
        }
        app.launchArguments = ["--ui-testing", "--reset-state", "--skip-onboarding",
                               "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL"]
        app.launch()
        app.launchArguments.removeAll { $0 == "--reset-state" }
        require("home.anchor")
        tab("设置")
        let motion = reachable("settings.motion")
        if motion.value as? String != "0" {
            motion.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        }
        expectValue(motion, "0")
        tab("此刻")
        reachable("home.start").tap()
        require("session.anchor")
        capture("01-standard-footer")
        let guidance = require("session.guidance")
        let end = require("session.end")
        attach("guidance: \(guidance.frame), hittable: \(guidance.isHittable)\nexit: \(end.frame), hittable: \(end.isHittable)", "footer-native-bounds")
        XCTAssertTrue(guidance.isHittable && end.isHittable)
        require("session.more").tap()
        let globalReason = require("session.motionUnavailable")
        XCTAssertEqual(globalReason.label, "光影流动已在设置中关闭")
        XCTAssertFalse(globalReason.isEnabled)
        XCTAssertFalse(element("session.toggleMotion").exists)
        capture("02-global-off-reason")
        dismissMenu()
        dismissPractice("session.close")
        tab("设置")
        expectValue(reachable("settings.motion"), "0")
        reachable("settings.motion").coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        expectValue(require("settings.motion"), "1")
        tab("此刻")
        reachable("home.start").tap()
        require("session.anchor")
        require("session.more").tap()
        XCTAssertEqual(require("session.toggleMotion").label, "让画面停一会儿")
        require("session.toggleMotion").tap()
        require("session.more").tap()
        XCTAssertEqual(require("session.toggleMotion").label, "让画面继续")
        dismissMenu()

        _ = systemReduceMotion(settings, setTo: true)
        app.activate()
        require("session.anchor")
        require("session.more").tap()
        let systemReason = require("session.motionUnavailable")
        XCTAssertEqual(systemReason.label, "系统已开启减少动态效果")
        XCTAssertFalse(systemReason.isEnabled)
        XCTAssertFalse(element("session.toggleMotion").exists)
        capture("03-system-reduce-motion-reason")
        dismissMenu()
        _ = systemReduceMotion(settings, setTo: false)
        app.activate()
        require("session.anchor")
        require("session.more").tap()
        XCTAssertEqual(require("session.toggleMotion").label, "让画面继续",
                       "The per-visit frozen choice must survive a higher-level restriction.")
        capture("04-per-visit-choice-preserved")
        require("session.toggleMotion").tap()
        require("session.guidance").tap()
        require("session.guidance.content")
        reachable("session.guidance.return").tap()
        require("session.anchor")
        dismissPractice("session.end")
        require("home.anchor")
    }

    func testJAccessibleFooterHasOpaqueReadingBoundary() {
        for (landscape, dark) in [(false, true), (true, false)] {
            capturePrefix = "\(landscape ? "landscape" : "portrait")-AXXXL-\(dark ? "dark" : "light")-opaque-footer"
            XCUIDevice.shared.orientation = landscape ? .landscapeLeft : .portrait
            XCUIDevice.shared.appearance = dark ? .dark : .light
            app.launchArguments = ["--ui-testing", "--reset-state", "--skip-onboarding",
                                   "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
                                   "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
            app.launch()
            app.launchArguments.removeAll { $0 == "--reset-state" }
            require("home.anchor")
            XCTAssertEqual(app.frame.width > app.frame.height, landscape)
            tab("设置")
            reachable("settings.appearance").tap()
            let choice = app.buttons[dark ? "深色" : "浅色"]
            XCTAssertTrue(choice.waitForExistence(timeout: 5)); choice.tap()
            XCTAssertTrue(require("settings.appearance").label.contains(dark ? "深色" : "浅色"))
            app.open(URL(string: "cikemindfulness://practice/breath-place")!)
            let anchor = require("session.anchor").label
            let support = require("session.support").label
            capture("01-initial-reading-boundary")
            attach(app.debugDescription, "initial-reading-AX")
            let guidance = require("session.guidance")
            let end = require("session.end")
            attach("guidance: \(guidance.frame), hittable: \(guidance.isHittable)\nexit: \(end.frame), hittable: \(end.isHittable)", "footer-native-bounds")
            XCTAssertTrue(guidance.isHittable && end.isHittable)
            XCTAssertEqual(app.buttons.matching(identifier: "session.guidance").count, 1)
            XCTAssertEqual(app.buttons.matching(identifier: "session.end").count, 1)
            revealBottom(require("session.support"), before: guidance.frame.minY - 8)
            capture("02-support-bottom-readable")
            guidance.tap()
            require("session.guidance.content")
            require("session.detail.close").tap()
            XCTAssertEqual(require("session.anchor").label, anchor)
            XCTAssertEqual(require("session.support").label, support)
            dismissPractice("session.end")
            require("home.anchor")
            app.terminate()
        }
    }

    /// Bounded read-only check immediately below the accessibility art cutoff.
    func testKStandardXXLAndXXXLReadingScrims() {
        for category in ["XXL", "XXXL"] {
            for dark in [false, true] {
                capturePrefix = "portrait-\(category)-\(dark ? "dark" : "light")-scrim-app-override"
                XCUIDevice.shared.orientation = .portrait
                app.launchArguments = ["--ui-testing", "--reset-state", "--skip-onboarding",
                                       "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
                                       "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategory\(category)"]
                app.launch()
                app.launchArguments.removeAll { $0 == "--reset-state" }
                require("home.anchor")
                tab("设置")
                reachable("settings.appearance").tap()
                let choice = app.buttons[dark ? "深色" : "浅色"]
                XCTAssertTrue(choice.waitForExistence(timeout: 5)); choice.tap()
                XCTAssertTrue(require("settings.appearance").label.contains(dark ? "深色" : "浅色"))
                app.open(URL(string: "cikemindfulness://practice/breath-place")!)
                let anchor = require("session.anchor")
                let support = require("session.support")
                let guidance = require("session.guidance")
                let text = support.label
                XCTAssertTrue(text.contains("不舒服"))
                XCTAssertTrue(require("session.close").isHittable)
                XCTAssertTrue(require("session.end").isHittable)
                attach("Category: UICTContentSizeCategory\(category) (standard, not accessibility)\nScreen: \(app.frame)\nAnchor: \(anchor.frame)\nSupport: \(support.frame)\nGuidance: \(guidance.frame)\nSupport text: \(text)", "reading-bounds")
                capture("01-entry")
                // Two real ambient phases, without changing text or its scrim.
                Thread.sleep(forTimeInterval: 5)
                XCTAssertEqual(support.label, text)
                capture("02-later-phase")
                attach(app.debugDescription, "reading-AX")
                dismissPractice("session.end")
                app.terminate()
            }
        }
    }

    func testLHomeXXXLAndAccessibilityHiddenTextObservation() {
        XCUIDevice.shared.orientation = .portrait
        capturePrefix = "portrait-XXXL-light-home-observation"
        app.launchArguments = ["--ui-testing", "--reset-state", "--skip-onboarding",
                               "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXXXL"]
        app.launch(); app.launchArguments.removeAll { $0 == "--reset-state" }
        require("home.anchor")
        tab("设置"); reachable("settings.appearance").tap()
        XCTAssertTrue(app.buttons["浅色"].waitForExistence(timeout: 5)); app.buttons["浅色"].tap()
        tab("此刻")
        reachable("home.family.breath").tap()
        scrollToTop("home.companion")
        capture("01-breath-invitation")
        attach("Home anchor: \(require("home.anchor").frame)\nHome title: \(require("home.title").frame)\nEntry: \(require("home.start").frame)", "reading-bounds")
        app.terminate()

        capturePrefix = "portrait-AXXXL-dark-hidden-text-observation"
        app.launchArguments = ["--ui-testing", "--reset-state", "--skip-onboarding",
                               "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch(); app.launchArguments.removeAll { $0 == "--reset-state" }
        require("home.anchor")
        tab("设置"); reachable("settings.appearance").tap()
        XCTAssertTrue(app.buttons["深色"].waitForExistence(timeout: 5)); app.buttons["深色"].tap()
        app.open(URL(string: "cikemindfulness://practice/breath-place")!)
        let cue = require("session.anchor").label
        require("session.more").tap(); require("session.toggleText").tap()
        require("session.showText")
        XCTAssertFalse(element("session.anchor").exists)
        XCTAssertFalse(element("session.support").exists)
        XCTAssertTrue(require("session.close").isHittable)
        XCTAssertTrue(require("session.end").isHittable)
        capture("01-hidden-reading-layer")
        attach(app.debugDescription, "hidden-state-AX")
        require("session.showText").tap()
        XCTAssertEqual(require("session.anchor").label, cue)
        dismissPractice("session.end")
    }

    func testMIntrinsicHomeScrimAndAccessibleHiddenField() {
        XCUIDevice.shared.orientation = .portrait
        for dark in [false, true] {
            capturePrefix = "portrait-XXXL-\(dark ? "dark" : "light")-intrinsic-home-scrim"
            app.launchArguments = ["--ui-testing", "--reset-state", "--skip-onboarding",
                                   "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
                                   "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXXXL"]
            app.launch(); app.launchArguments.removeAll { $0 == "--reset-state" }
            require("home.anchor"); tab("设置"); reachable("settings.appearance").tap()
            let choice = app.buttons[dark ? "深色" : "浅色"]
            XCTAssertTrue(choice.waitForExistence(timeout: 5)); choice.tap()
            tab("此刻"); reachable("home.family.breath").tap(); scrollToTop("home.companion")
            capture("01-breath-invitation")
            attach("Home anchor: \(require("home.anchor").frame)\nHome title: \(require("home.title").frame)\nEntry: \(require("home.start").frame)", "reading-bounds")
            app.terminate()
        }

        capturePrefix = "portrait-AXXXL-dark-permitted-hidden-field"
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        let originalReducedMotion = systemReduceMotion(settings, setTo: false)
        defer { _ = systemReduceMotion(settings, setTo: originalReducedMotion); settings.terminate() }
        app.launchArguments = ["--ui-testing", "--reset-state", "--skip-onboarding",
                               "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch(); app.launchArguments.removeAll { $0 == "--reset-state" }
        require("home.anchor"); tab("设置"); reachable("settings.appearance").tap()
        XCTAssertTrue(app.buttons["深色"].waitForExistence(timeout: 5)); app.buttons["深色"].tap()
        let motion = reachable("settings.motion")
        if motion.value as? String != "0" {
            motion.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        }
        expectValue(motion, "0")
        app.open(URL(string: "cikemindfulness://practice/breath-place")!)
        let cue = require("session.anchor").label
        require("session.more").tap(); require("session.toggleText").tap(); require("session.showText")
        let globalA = fieldPixels("01-global-off-a")
        Thread.sleep(forTimeInterval: 2)
        let globalB = fieldPixels("02-global-off-b")
        XCTAssertEqual(changedPixels(globalA, globalB), 0)
        XCTAssertGreaterThan(distinctColors(globalA), 40, "A complete static field must remain visible when global motion is off.")
        dismissPractice("session.end")
        tab("设置"); scrollToTop("settings.appearance")
        reachable("settings.motion").coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        expectValue(require("settings.motion"), "1")
        app.open(URL(string: "cikemindfulness://practice/breath-place")!)
        XCTAssertEqual(require("session.anchor").label, cue)
        require("session.more").tap(); require("session.toggleText").tap(); require("session.showText")
        let movingA = fieldPixels("03-moving-a")
        Thread.sleep(forTimeInterval: 2)
        let movingB = fieldPixels("04-moving-b")
        let movingChanged = changedPixels(movingA, movingB)
        XCTAssertGreaterThan(movingChanged, 1000)
        require("session.more").tap(); require("session.toggleMotion").tap(); require("session.showText")
        let frozenA = fieldPixels("05-manually-frozen-a")
        Thread.sleep(forTimeInterval: 2)
        let frozenB = fieldPixels("06-manually-frozen-b")
        XCTAssertEqual(changedPixels(frozenA, frozenB), 0)
        require("session.showText").tap()
        XCTAssertEqual(require("session.anchor").label, cue)
        capture("07-text-restored-art-omitted")
        require("session.more").tap(); require("session.toggleText").tap(); require("session.showText")
        let frozenAgainA = fieldPixels("08-hidden-again-frozen-a")
        Thread.sleep(forTimeInterval: 2)
        let frozenAgainB = fieldPixels("09-hidden-again-frozen-b")
        XCTAssertEqual(changedPixels(frozenAgainA, frozenAgainB), 0)
        require("session.more").tap()
        XCTAssertEqual(require("session.toggleMotion").label, "让画面继续")
        require("session.toggleMotion").tap()
        _ = systemReduceMotion(settings, setTo: true)
        app.activate(); require("session.showText")
        let reducedA = fieldPixels("10-system-reduced-a")
        Thread.sleep(forTimeInterval: 2)
        let reducedB = fieldPixels("11-system-reduced-b")
        XCTAssertEqual(changedPixels(reducedA, reducedB), 0)
        XCTAssertGreaterThan(distinctColors(reducedA), 40)
        require("session.showText").tap()
        XCTAssertEqual(require("session.anchor").label, cue)
        XCTAssertTrue(require("session.end").isHittable)
        capture("12-final-restored-cue")
        attach("ROI: instrument frame excluding text/navigation/footer, recorded alongside each capture. Moving changed pixels: \(movingChanged). Global off, manual freeze, hidden-again freeze and real OS Reduce Motion changed pixels: 0 each. Global-off distinct RGB colors: \(distinctColors(globalA)); system-reduced colors: \(distinctColors(reducedA)).", "hidden-field-pixel-checks")
        dismissPractice("session.end")
    }

    private func fieldPixels(_ name: String) -> [UInt8] {
        let shot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = "\(capturePrefix)-\(name)"; attachment.lifetime = .keepAlways; add(attachment)
        guard let image = shot.image.cgImage else { XCTFail("No native screenshot image"); return [] }
        let scale = CGFloat(image.width) / app.frame.width
        let instrument = app.instrumentBounds
        XCTAssertGreaterThan(instrument.height, 100)
        attach("Instrument: \(instrument)", "\(name)-bounds")
        let rect = instrument.applying(CGAffineTransform(scaleX: scale, y: scale)).integral
        guard let cropped = image.cropping(to: rect) else { XCTFail("No native field crop"); return [] }
        var bytes = [UInt8](repeating: 0, count: cropped.width * cropped.height * 4)
        let success = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress, width: cropped.width, height: cropped.height,
                                          bitsPerComponent: 8, bytesPerRow: cropped.width * 4,
                                          space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            context.draw(cropped, in: CGRect(x: 0, y: 0, width: CGFloat(cropped.width), height: CGFloat(cropped.height)))
            return true
        }
        XCTAssertTrue(success)
        return bytes
    }

    private func changedPixels(_ a: [UInt8], _ b: [UInt8]) -> Int {
        XCTAssertEqual(a.count, b.count)
        guard a.count == b.count else { return -1 }
        return stride(from: 0, to: a.count, by: 4).filter { index in
            (0..<3).contains { abs(Int(a[index + $0]) - Int(b[index + $0])) > 2 }
        }.count
    }

    private func distinctColors(_ bytes: [UInt8]) -> Int {
        Set(stride(from: 0, to: bytes.count, by: 4).map { index in
            UInt32(bytes[index]) << 16 | UInt32(bytes[index + 1]) << 8 | UInt32(bytes[index + 2])
        }).count
    }

    private func dismissMenu() {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.60)).tap()
    }

    private func expectValue(_ target: XCUIElement, _ value: String) {
        let expected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: target)
        XCTAssertEqual(XCTWaiter.wait(for: [expected], timeout: 5), .completed)
    }

    @discardableResult private func systemReduceMotion(_ settings: XCUIApplication, setTo enabled: Bool) -> Bool {
        settings.activate()
        let toggle = settings.switches["REDUCE_MOTION"]
        if !toggle.waitForExistence(timeout: 1) {
            settings.terminate()
            settings.launchArguments = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL"]
            settings.launch()
            let accessibility = settings.buttons["com.apple.settings.accessibility"]
            for _ in 0..<18 {
                if accessibility.exists && accessibility.isHittable { break }
                settings.swipeUp()
            }
            XCTAssertTrue(accessibility.exists && accessibility.isHittable)
            accessibility.tap()
            let motion = settings.buttons["MOTION_TITLE"]
            for _ in 0..<12 {
                if motion.exists && motion.isHittable { break }
                settings.swipeUp()
            }
            XCTAssertTrue(motion.exists && motion.isHittable)
            motion.tap()
        }
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        let previous = toggle.value as? String == "1"
        let expected = enabled ? "1" : "0"
        if toggle.value as? String != expected {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        }
        expectValue(toggle, expected)
        capture("system-reduce-motion-\(expected)")
        return previous
    }

    private func audit(landscape: Bool, largeType: Bool, dark: Bool) {
        capturePrefix = "\(landscape ? "landscape" : "portrait")-\(largeType ? "AXXXL" : "standard")-\(dark ? "dark" : "light")"
        XCUIDevice.shared.appearance = dark ? .dark : .light
        XCUIDevice.shared.orientation = landscape ? .landscapeLeft : .portrait
        app.launchArguments = ["--ui-testing", "--reset-state", "--skip-onboarding",
                               "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launchArguments += ["-UIPreferredContentSizeCategoryName",
                                largeType ? "UICTContentSizeCategoryAccessibilityXXXL" : "UICTContentSizeCategoryL"]
        app.launch()
        // XCUIApplication.open may relaunch; subsequent URL opens must retain
        // the preferences chosen through the native UI below.
        app.launchArguments.removeAll { $0 == "--reset-state" }
        require("home.anchor")
        // The configured orientation must actually reach the app; no cropped
        // portrait screenshot is silently labeled as landscape evidence.
        XCTAssertEqual(app.frame.width > app.frame.height, landscape)
        attach("Screen: \(app.frame); requested public appearance: \(XCUIDevice.shared.appearance.rawValue); maximum type: \(largeType). Main captures use explicit app appearance override.", "environment")
        capture("00-system-request-before-app-override")
        tab("设置")
        reachable("settings.appearance").tap()
        let appearanceChoice = app.buttons[dark ? "深色" : "浅色"]
        XCTAssertTrue(appearanceChoice.waitForExistence(timeout: 5))
        appearanceChoice.tap()
        XCTAssertTrue(require("settings.appearance").label.contains(dark ? "深色" : "浅色"))
        tab("此刻")
        capturePrefix += "-app-override"
        capture("01-home-top")
        attach(app.debugDescription, "home-top-AX")
        reachable("home.start").tap()
        require("session.anchor")
        XCTAssertTrue(require("session.close").isHittable)
        dismissPractice("session.close")
        require("home.anchor")
        capture("02-home-restored")
        reachable("home.family.emotion").tap()
        capture("02b-home-family-reached")

        // The longest breathing support includes the essential alternative.
        app.open(URL(string: "cikemindfulness://practice/breath-place")!)
        let anchor = require("session.anchor").label
        let support = require("session.support").label
        XCTAssertTrue(support.contains("不舒服"))
        XCTAssertTrue(require("session.close").isHittable)
        capture("03-practice-top")
        attach(app.debugDescription, "practice-top-AX")
        reachable("session.support")
        revealBottom(require("session.support"), before: require("session.guidance").frame.minY - 8)
        capture("04-practice-support-reached")
        XCTAssertEqual(require("session.anchor").label, anchor)
        XCTAssertEqual(require("session.support").label, support)
        let guidance = require("session.guidance")
        let end = require("session.end")
        attach("guidance: \(guidance.frame), hittable: \(guidance.isHittable)\nexit: \(end.frame), hittable: \(end.isHittable)", "footer-native-bounds")
        XCTAssertTrue(guidance.isHittable, "Fixed guidance must remain tappable.")
        XCTAssertTrue(end.isHittable, "Fixed direct exit must remain tappable.")
        guidance.tap()
        require("session.guidance.content")
        capture("05-guidance-top")
        let returnButton = reachable("session.guidance.return")
        XCTAssertEqual(returnButton.label, "收起引导")
        capture("06-guidance-return-reached")
        attach(app.debugDescription, "guidance-bottom-AX")
        returnButton.tap()
        XCTAssertEqual(require("session.anchor").label, anchor)
        XCTAssertEqual(require("session.support").label, support)
        dismissPractice("session.end")
        require("home.anchor")

        tab("练习")
        require("library.family")
        capture("07-library-top")
        reachable("practice.hands-contact").tap()
        dismissPractice("session.close")
        scrollToTop("library.family")
        reachable("library.family").tap()
        reachable("library.family.emotion").tap()
        let lastPractice = reachable("practice.emotion-pleasant", maxSwipes: 24)
        capture("08-library-last-row-reached")
        lastPractice.tap()
        XCTAssertEqual(require("session.anchor").label, "此刻有没有什么，让你觉得有一点点舒服？")
        dismissPractice("session.close")

        tab("设置")
        scrollToTop("settings.appearance")
        XCTAssertTrue(reachable("settings.appearance").label.contains(dark ? "深色" : "浅色"),
                      "URL traversal must preserve the selected in-app appearance.")
        capture("09-settings-top")
        let motion = reachable("settings.motion")
        XCTAssertTrue(motion.isHittable)
        let history = reachable("settings.history", maxSwipes: 20)
        capture("10-settings-history-reached")
        history.tap()
        require("history.content")
        capture("11-recently-opened")
        dismissSheet()
        // The underlying native list intentionally preserves its scroll offset.
        scrollToTop("settings.appearance")
        reachable("settings.companion").tap()
        require("companion.introduction")
        capture("12-presence-top")
        let widget = reachable("companion.widgetGuide")
        widget.tap()
        require("guide.widget")
        capture("13-widget-guide-top")
        let finalInstruction = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "添加矩形小组件")).firstMatch
        scrollUntilHittable(finalInstruction, maxSwipes: 20)
        XCTAssertTrue(finalInstruction.isHittable)
        revealBottom(finalInstruction, before: app.frame.maxY - 20)
        capture("14-widget-guide-instructions-reached")
        attach(app.debugDescription, "widget-guide-AX")
        let back = app.navigationBars["锁屏小组件"].buttons.element(boundBy: 0)
        XCTAssertTrue(back.isHittable)
        back.tap()
        XCTAssertTrue(app.navigationBars["锁屏上的一句话"].waitForExistence(timeout: 8))
        dismissSheet()
        XCTAssertTrue(app.navigationBars["设置"].exists)
        attach("All named surfaces were reached with public taps/scrolls; no activity was started.", "completed-surface-traversal")
    }

    private func dismissPractice(_ id: String) {
        require(id).tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element("session.close"))
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: 8), .completed,
                       "Wait for native dismissal before interacting with the revealed screen.")
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    @discardableResult private func require(_ id: String) -> XCUIElement {
        let target = element(id)
        XCTAssertTrue(target.waitForExistence(timeout: 10), "Missing \(id)")
        return target
    }

    @discardableResult private func reachable(_ id: String, maxSwipes: Int = 16) -> XCUIElement {
        let target = element(id)
        scrollUntilHittable(target, maxSwipes: maxSwipes)
        XCTAssertTrue(visiblyHittable(target), "Could not reach \(id) by scrolling")
        return target
    }

    private func scrollUntilHittable(_ target: XCUIElement, maxSwipes: Int) {
        for _ in 0..<maxSwipes {
            if visiblyHittable(target) { return }
            let above = target.exists && target.frame.midY < visibleContentBounds().minY
            scroll(up: !above)
        }
    }

    private func visiblyHittable(_ target: XCUIElement) -> Bool {
        guard target.exists, target.isHittable else { return false }
        let bounds = visibleContentBounds()
        return target.frame.midY >= bounds.minY && target.frame.midY <= bounds.maxY
            && target.frame.intersects(bounds)
    }

    private func visibleContentBounds() -> CGRect {
        var bounds = app.frame
        let navBottom = app.navigationBars.allElementsBoundByIndex.filter { $0.isHittable }.map { $0.frame.maxY }.max() ?? bounds.minY
        bounds.origin.y = navBottom + 4
        var bottom = app.frame.maxY - 8
        let tabBar = app.tabBars.firstMatch
        if tabBar.exists && tabBar.isHittable { bottom = min(bottom, tabBar.frame.minY - 6) }
        let guidance = element("session.guidance")
        if guidance.exists && guidance.isHittable && !element("session.detail.close").exists {
            bottom = min(bottom, guidance.frame.minY - 8)
        }
        bounds.size.height = max(32, bottom - bounds.minY)
        return bounds
    }

    private func revealBottom(_ target: XCUIElement, before bottom: CGFloat) {
        for _ in 0..<20 {
            if target.frame.maxY <= bottom { return }
            scroll(up: true)
        }
        XCTAssertLessThanOrEqual(target.frame.maxY, bottom, "The final line must be reachable above fixed controls.")
    }

    private func scrollToTop(_ id: String) {
        for _ in 0..<24 {
            if visiblyHittable(element(id)) { return }
            scroll(up: false)
        }
        XCTAssertTrue(visiblyHittable(element(id)), "Could not restore earlier row \(id)")
    }

    private func dismissSheet() {
        require("sheet.done").tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element("sheet.done"))
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: 8), .completed)
    }

    private func scroll(up: Bool) {
        let bounds = visibleContentBounds()
        let x = bounds.midX
        let top = bounds.minY + bounds.height * 0.20
        let bottom = bounds.minY + bounds.height * 0.80
        let origin = app.coordinate(withNormalizedOffset: .zero)
        let start = origin.withOffset(CGVector(dx: x, dy: up ? bottom : top))
        let finish = origin.withOffset(CGVector(dx: x, dy: up ? top : bottom))
        start.press(forDuration: 0.05, thenDragTo: finish)
    }

    private func tab(_ title: String) {
        let button = app.tabBars.buttons[title]
        XCTAssertTrue(button.waitForExistence(timeout: 8))
        XCTAssertTrue(button.isHittable)
        button.tap()
    }

    private func capture(_ suffix: String) {
        XCTContext.runActivity(named: "\(capturePrefix)-\(suffix)") { activity in
            let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            attachment.name = "\(capturePrefix)-\(suffix)"
            attachment.lifetime = .keepAlways
            activity.add(attachment)
        }
    }

    private func attach(_ text: String, _ suffix: String) {
        let attachment = XCTAttachment(string: text)
        attachment.name = "\(capturePrefix)-\(suffix)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
