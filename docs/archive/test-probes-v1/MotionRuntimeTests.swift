import XCTest
import UIKit

/// Pixel assertions on the real running app; no overridden environment or injected animation time.
@MainActor
final class MotionRuntimeTests: XCTestCase {
    private let app = XCUIApplication(bundleIdentifier: "com.local.cikemindfulness")

    func testNativeMotionLifecycle() throws {
        try startPractice("breath-place")
        let movingA = try artwork("runtime-moving-a")
        Thread.sleep(forTimeInterval: 4)
        let movingB = try artwork("runtime-moving-b")
        XCTAssertGreaterThan(changedChannels(movingA, movingB), 1_000, "The foreground artwork must actually move.")

        element("session.pause").tap()
        XCTAssertTrue(element("session.pause").label.contains("继续"))
        Thread.sleep(forTimeInterval: 1)
        let pausedA = try artwork("runtime-paused-a")
        Thread.sleep(forTimeInterval: 2)
        let pausedB = try artwork("runtime-paused-b")
        XCTAssertEqual(changedChannels(pausedA, pausedB), 0, "Manual pause must freeze the artwork exactly.")

        element("session.pause").tap()
        Thread.sleep(forTimeInterval: 2)
        let resumed = try artwork("runtime-resumed")
        XCTAssertGreaterThan(changedChannels(pausedB, resumed), 1_000, "Explicit resume must restart movement.")

        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 5) || app.state == .runningBackgroundSuspended)
        Thread.sleep(forTimeInterval: 3)
        app.activate()
        XCTAssertTrue(element("session.pause").label.contains("继续"))
        Thread.sleep(forTimeInterval: 1)
        let returnedA = try artwork("runtime-background-return-a")
        Thread.sleep(forTimeInterval: 2)
        let returnedB = try artwork("runtime-background-return-b")
        XCTAssertEqual(changedChannels(returnedA, returnedB), 0, "Background return must stay frozen until explicit resume.")
        element("session.pause").tap()
        Thread.sleep(forTimeInterval: 2)
        let foregroundResume = try artwork("runtime-background-resumed")
        XCTAssertGreaterThan(changedChannels(returnedB, foregroundResume), 1_000)
        app.terminate()
    }

    func testNativeHomeAutomaticallyResumesAfterBackground() throws {
        app.launchArguments = ["--ui-testing", "--reset-state", "--skip-onboarding",
                               "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        XCTAssertTrue(element("home.start").waitForExistence(timeout: 10))
        let region = CGRect(x: 210, y: 650, width: 790, height: 670)
        let a = try artwork("runtime-home-a", region: region)
        Thread.sleep(forTimeInterval: 3)
        let b = try artwork("runtime-home-b", region: region)
        XCTAssertGreaterThan(changedChannels(a, b), 1_000)
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 5) || app.state == .runningBackgroundSuspended)
        Thread.sleep(forTimeInterval: 3)
        app.activate()
        XCTAssertTrue(element("home.start").waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        let resumedA = try artwork("runtime-home-auto-resume-a", region: region)
        Thread.sleep(forTimeInterval: 3)
        let resumedB = try artwork("runtime-home-auto-resume-b", region: region)
        XCTAssertGreaterThan(changedChannels(resumedA, resumedB), 1_000,
                             "MotionTimeline automatically resumes after foreground activation when animated remains true.")
        app.terminate()
    }

    func testNativeFlowMoves() throws {
        try startPractice("emotion-name")
        let a = try artwork("runtime-flow-a")
        Thread.sleep(forTimeInterval: 5)
        let b = try artwork("runtime-flow-b")
        XCTAssertGreaterThan(changedChannels(a, b), 1_000)
        app.terminate()
    }

    func testNativePetalVideoEvidence() throws {
        try startPractice("breath-place")
        let a = try artwork("runtime-video-start")
        Thread.sleep(forTimeInterval: 9)
        let b = try artwork("runtime-video-end")
        XCTAssertGreaterThan(changedChannels(a, b), 1_000)
        app.terminate()
    }

    func testNativeSystemReduceMotion() throws {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.terminate()
        settings.launch()
        settings.buttons["com.apple.settings.accessibility"].tap()
        settings.buttons["MOTION_TITLE"].tap()
        let reduceMotion = settings.switches["REDUCE_MOTION"]
        XCTAssertTrue(reduceMotion.waitForExistence(timeout: 5))
        // This dedicated QA simulator starts and finishes with Reduce Motion disabled.
        if (reduceMotion.value as? String) == "1" {
            tapSystemSwitch(reduceMotion)
            XCTAssertTrue(waitForSwitch(reduceMotion, value: "0"))
        }
        defer {
            settings.activate()
            _ = settings.wait(for: .runningForeground, timeout: 5)
            Thread.sleep(forTimeInterval: 1)
            if (reduceMotion.value as? String) == "1" {
                tapSystemSwitch(reduceMotion)
                XCTAssertTrue(waitForSwitch(reduceMotion, value: "0"))
            }
            settings.terminate()
        }
        tapSystemSwitch(reduceMotion)
        XCTAssertTrue(waitForSwitch(reduceMotion, value: "1"))
        captureSystem("runtime-system-reduce-motion-on")
        try startPractice("breath-place")
        let a = try artwork("runtime-reduce-motion-a")
        Thread.sleep(forTimeInterval: 4)
        let b = try artwork("runtime-reduce-motion-b")
        XCTAssertEqual(changedChannels(a, b), 0, "The real OS Reduce Motion setting must freeze the artwork.")

        settings.activate()
        XCTAssertTrue(settings.wait(for: .runningForeground, timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        tapSystemSwitch(reduceMotion)
        XCTAssertTrue(waitForSwitch(reduceMotion, value: "0"))
        captureSystem("runtime-system-reduce-motion-off")
        app.activate()
        XCTAssertTrue(element("session.pause").label.contains("继续"))
        element("session.pause").tap()
        Thread.sleep(forTimeInterval: 1)
        let resumedA = try artwork("runtime-reduce-motion-off-a")
        Thread.sleep(forTimeInterval: 3)
        let resumedB = try artwork("runtime-reduce-motion-off-b")
        XCTAssertGreaterThan(changedChannels(resumedA, resumedB), 1_000)
        app.terminate()
    }

    private func tapSystemSwitch(_ control: XCUIElement) {
        // iOS 27 exposes a labelled parent Switch containing the actual trailing switch.
        control.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
    }

    private func waitForSwitch(_ control: XCUIElement, value: String) -> Bool {
        XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: control)], timeout: 3) == .completed
    }

    private func captureSystem(_ name: String) {
        XCTContext.runActivity(named: name) { activity in
            let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            image.name = name
            image.lifetime = .keepAlways
            activity.add(image)
        }
    }

    private func startPractice(_ id: String) throws {
        app.launchArguments = ["--ui-testing", "--reset-state", "--skip-onboarding",
                               "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        XCTAssertTrue(element("home.start").waitForExistence(timeout: 10))
        app.open(URL(string: "cikemindfulness://practice/\(id)")!)
        XCTAssertTrue(element("session.close").waitForExistence(timeout: 10))
        XCTAssertFalse(XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch.exists,
                       "A system confirmation dialog invalidates motion evidence.")
        Thread.sleep(forTimeInterval: 1)
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    /// Captures only artwork on the QA iPhone 16 Pro, excluding timers, controls, and system chrome.
    private func artwork(_ name: String, region: CGRect = CGRect(x: 210, y: 390, width: 790, height: 810)) throws -> [UInt8] {
        let screenshot = XCUIScreen.main.screenshot()
        XCTContext.runActivity(named: name) { activity in
            let attachment = XCTAttachment(screenshot: screenshot)
            attachment.name = name
            attachment.lifetime = .keepAlways
            activity.add(attachment)
        }
        let image = try XCTUnwrap(screenshot.image.cgImage)
        XCTAssertEqual(image.width, 1206, "This visual regression ROI is calibrated to the QA iPhone 16 Pro.")
        let cropped = try XCTUnwrap(image.cropping(to: region))
        let width = cropped.width
        let height = cropped.height
        let context = try XCTUnwrap(CGContext(data: nil, width: width, height: height,
            bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(cropped, in: CGRect(x: 0, y: 0, width: width, height: height))
        let bytes = try XCTUnwrap(context.data).assumingMemoryBound(to: UInt8.self)
        return Array(UnsafeBufferPointer(start: bytes, count: width * height * 4))
    }

    private func changedChannels(_ a: [UInt8], _ b: [UInt8]) -> Int {
        XCTAssertEqual(a.count, b.count)
        return zip(a, b).reduce(0) { $0 + ($1.0 == $1.1 ? 0 : 1) }
    }
}
