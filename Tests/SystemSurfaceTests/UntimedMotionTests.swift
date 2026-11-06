import XCTest
import UIKit

/// Native V2 pixel/video evidence. Uses shipped UI, real time, and real OS accessibility settings.
@MainActor
final class UntimedMotionTests: XCTestCase {
    private let app = XCUIApplication(bundleIdentifier: "com.local.cikemindfulness")

    override func tearDownWithError() throws { app.terminate() }

    func testAPetalTwentySecondEvidence() throws { try recordField(family: "breath", prefix: "v2-petal") }
    func testBFlowTwentySecondEvidence() throws { try recordField(family: "emotion", prefix: "v2-flow") }
    func testEFeetTwentySecondEvidence() throws { try recordField(family: "feet", prefix: "v2-feet") }
    func testFHandsTwentySecondEvidence() throws { try recordField(family: "hands", prefix: "v2-hands") }

    func testCMotionFreezeContinueAndAutomaticForegroundResume() throws {
        try enter(family: "breath")
        let cue = currentCue()
        let movingA = try pixels("v2-lifecycle-moving-a")
        Thread.sleep(forTimeInterval: 3)
        let movingB = try pixels("v2-lifecycle-moving-b")
        XCTAssertGreaterThan(changed(movingA, movingB), 1_000)

        require("session.more").tap()
        XCTAssertEqual(require("session.toggleMotion").label, "让画面停一会儿")
        require("session.toggleMotion").tap()
        Thread.sleep(forTimeInterval: 1)
        let frozenA = try pixels("v2-frozen-a")
        Thread.sleep(forTimeInterval: 3)
        let frozenB = try pixels("v2-frozen-b")
        XCTAssertEqual(changed(frozenA, frozenB), 0, "Manual freeze must hold the actual artwork pixels.")

        require("session.more").tap()
        XCTAssertEqual(require("session.toggleMotion").label, "让画面继续")
        require("session.toggleMotion").tap()
        Thread.sleep(forTimeInterval: 1)
        let continuedA = try pixels("v2-continued-a")
        Thread.sleep(forTimeInterval: 3)
        let continuedB = try pixels("v2-continued-b")
        XCTAssertGreaterThan(changed(continuedA, continuedB), 1_000)

        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 5) || app.state == .runningBackgroundSuspended)
        Thread.sleep(forTimeInterval: 3)
        app.activate()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        let returnedA = try pixels("v2-auto-return-a")
        Thread.sleep(forTimeInterval: 3)
        let returnedB = try pixels("v2-auto-return-b")
        XCTAssertGreaterThan(changed(returnedA, returnedB), 1_000, "Foreground automatically resumes; there is no task resume action.")
        assertCue(cue)
        assertUntimed()
        let favorite = require("session.favorite")
        let before = favorite.value as? String
        favorite.tap()
        XCTAssertNotEqual(favorite.value as? String, before)
        capture("v2-favorite-changed")
        favorite.tap()
        XCTAssertEqual(favorite.value as? String, before)
        require("session.end").tap()
        XCTAssertTrue(require("home.start").isHittable)
        capture("v2-immediate-exit")
    }

    func testDRealSystemReduceMotion() throws {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.terminate()
        settings.launch()
        settings.buttons["com.apple.settings.accessibility"].tap()
        settings.buttons["MOTION_TITLE"].tap()
        let control = settings.switches["REDUCE_MOTION"]
        XCTAssertTrue(control.waitForExistence(timeout: 5))
        defer {
            settings.activate()
            _ = settings.wait(for: .runningForeground, timeout: 5)
            Thread.sleep(forTimeInterval: 1)
            if (control.value as? String) == "1" {
                toggleSystemSwitch(control)
                XCTAssertTrue(waitForSwitch(control, value: "0"))
            }
            settings.terminate()
        }
        if (control.value as? String) != "1" { toggleSystemSwitch(control) }
        XCTAssertTrue(waitForSwitch(control, value: "1"))
        capture("v2-os-reduce-motion-on")
        try enter(family: "emotion")
        let cue = currentCue()
        let a = try pixels("v2-reduce-motion-a")
        Thread.sleep(forTimeInterval: 4)
        let b = try pixels("v2-reduce-motion-b")
        XCTAssertEqual(changed(a, b), 0, "Real OS Reduce Motion overrides decorative animation.")
        settings.activate()
        XCTAssertTrue(settings.wait(for: .runningForeground, timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        toggleSystemSwitch(control)
        XCTAssertTrue(waitForSwitch(control, value: "0"))
        capture("v2-os-reduce-motion-off")
        app.activate()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        let resumedA = try pixels("v2-os-off-moving-a")
        Thread.sleep(forTimeInterval: 3)
        let resumedB = try pixels("v2-os-off-moving-b")
        XCTAssertGreaterThan(changed(resumedA, resumedB), 1_000, "Turning Reduce Motion off restores permitted motion without any practice resume action.")
        assertCue(cue)
        assertUntimed()
    }

    private func recordField(family: String, prefix: String) throws {
        try enter(family: family)
        let cue = currentCue()
        let start = ProcessInfo.processInfo.systemUptime
        let a = try pixels("\(prefix)-video-start")
        Thread.sleep(forTimeInterval: 10)
        let b = try pixels("\(prefix)-middle")
        assertCue(cue)
        Thread.sleep(forTimeInterval: 12)
        let c = try pixels("\(prefix)-end")
        XCTAssertGreaterThanOrEqual(ProcessInfo.processInfo.systemUptime - start, 22)
        XCTAssertGreaterThan(changed(a, b), 1_000)
        XCTAssertGreaterThan(changed(b, c), 1_000)
        assertCue(cue)
        assertUntimed()
    }

    private func enter(family: String) throws {
        app.launchArguments = ["--ui-testing", "--reset-state", "--skip-onboarding",
                               "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        let familyButton = require("home.family.\(family)")
        reveal(familyButton)
        familyButton.tap()
        capture("v2-selected-\(family)")
        let start = require("home.start")
        if !start.isHittable { app.swipeDown() }
        XCTAssertTrue(start.isHittable)
        start.tap()
        require("session.anchor")
        require("session.support")
        XCTAssertFalse(XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch.exists)
        Thread.sleep(forTimeInterval: 1)
        assertUntimed()
    }

    private func currentCue() -> [String] { [require("session.anchor").label, require("session.support").label] }
    private func assertCue(_ cue: [String]) { XCTAssertEqual(currentCue(), cue, "The invitation must remain unchanged while the light moves.") }
    private func assertUntimed() {
        for identifier in ["session.pause", "session.progress", "session.completed", "session.done"] {
            XCTAssertFalse(element(identifier).exists)
        }
        for label in app.staticTexts.allElementsBoundByIndex.map(\.label) {
            XCTAssertNil(label.range(of: #"^\s*\d+\s*/\s*\d+\s*$|倒计时|剩余\s*\d|^\s*\d+\s*秒\s*$"#, options: .regularExpression))
        }
    }
    private func element(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }
    @discardableResult private func require(_ id: String) -> XCUIElement {
        let value = element(id)
        XCTAssertTrue(value.waitForExistence(timeout: 10), "Missing \(id)")
        return value
    }
    private func reveal(_ target: XCUIElement) {
        for _ in 0..<4 { if target.isHittable { return }; app.swipeUp() }
        XCTAssertTrue(target.isHittable)
    }
    private func toggleSystemSwitch(_ control: XCUIElement) {
        control.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
    }
    private func waitForSwitch(_ control: XCUIElement, value: String) -> Bool {
        XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: control)], timeout: 3) == .completed
    }
    @discardableResult private func capture(_ name: String) -> XCUIScreenshot {
        let screenshot = XCUIScreen.main.screenshot()
        XCTContext.runActivity(named: name) { activity in
            let attachment = XCTAttachment(screenshot: screenshot)
            attachment.name = name
            attachment.lifetime = .keepAlways
            activity.add(attachment)
        }
        return screenshot
    }
    private func pixels(_ name: String) throws -> [UInt8] {
        let supportBottom = require("session.support").frame.maxY
        let controlsTop = require("session.guidance").frame.minY
        let screenshot = capture(name)
        let image = try XCTUnwrap(screenshot.image.cgImage)
        let scale = CGFloat(image.width) / app.frame.width
        let top = max(supportBottom + 32, app.frame.height * 0.39)
        let bottom = controlsTop - 32
        XCTAssertGreaterThan(bottom - top, 150)
        let region = CGRect(x: 20 * scale, y: top * scale, width: (app.frame.width - 40) * scale,
                            height: (bottom - top) * scale).integral
        XCTContext.runActivity(named: "\(name)-region") { activity in
            let text = XCTAttachment(string: "{\"x\":\(region.minX),\"y\":\(region.minY),\"width\":\(region.width),\"height\":\(region.height)}")
            text.name = "\(name)-region"
            text.lifetime = .keepAlways
            activity.add(text)
        }
        let cropped = try XCTUnwrap(image.cropping(to: region))
        let context = try XCTUnwrap(CGContext(data: nil, width: cropped.width, height: cropped.height,
            bitsPerComponent: 8, bytesPerRow: cropped.width * 4, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(cropped, in: CGRect(x: 0, y: 0, width: cropped.width, height: cropped.height))
        let bytes = try XCTUnwrap(context.data).assumingMemoryBound(to: UInt8.self)
        return Array(UnsafeBufferPointer(start: bytes, count: cropped.width * cropped.height * 4))
    }
    private func changed(_ a: [UInt8], _ b: [UInt8]) -> Int {
        XCTAssertEqual(a.count, b.count)
        return zip(a, b).reduce(0) { $0 + ($1.0 == $1.1 ? 0 : 1) }
    }
}
