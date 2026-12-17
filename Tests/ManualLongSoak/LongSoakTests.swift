import XCTest

/// Deliberately leaves one local Live Activity running on a dedicated simulator.
/// Never run this on the ordinary QA or review device.
@MainActor
final class LongSoakTests: XCTestCase {
    let app = XCUIApplication(bundleIdentifier: "com.local.cikemindfulness")
    let system = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    func testStartEightHourSoak() throws {
        let environment = ProcessInfo.processInfo.environment
        guard environment["CIKE_ENABLE_EIGHT_HOUR_SOAK"] == "1",
              let expectedDevice = environment["CIKE_SOAK_DEVICE"],
              !expectedDevice.isEmpty,
              environment["SIMULATOR_UDID"] == expectedDevice else {
            throw XCTSkip("Manual eight-hour test requires explicit opt-in and an exact dedicated simulator UDID; no app was launched.")
        }
        app.launchArguments = ["--ui-testing", "--reset-state", "--skip-onboarding", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        let home = element("home.start")
        XCTAssertTrue(home.waitForExistence(timeout: 12))
        let changingInvitation = environment["CIKE_SOAK_REPLACE_INVITATION"] == "1"
        if changingInvitation {
            element("home.choose").tap()
            element("home.feeling.tense").tap()
            element("home.choose.done").tap()
        }
        let companion = element("home.companion")
        for _ in 0..<5 where !companion.isHittable { app.swipeUp() }
        companion.tap()
        let start = element("companion.start")
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        for _ in 0..<5 where !start.isHittable { app.swipeUp() }
        guard start.isEnabled else { throw XCTSkip("Live Activities unavailable; no soak started.") }
        let before = Date()
        start.tap()
        XCTAssertTrue(element("companion.end").waitForExistence(timeout: 12))
        let after = Date()
        let endLabel = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "将在")).firstMatch.label
        let original = element("companion.invitation").label
        if changingInvitation {
            XCTAssertEqual(original, "留意双手被托住的感觉")
            element("sheet.done").tap()
            app.tabBars.buttons["练习"].tap()
            element("practice.hands-contact").tap()
            element("session.more").tap()
            element("session.companion").tap()
            let change = element("companion.replace")
            XCTAssertTrue(change.waitForExistence(timeout: 10))
            change.tap()
            app.alerts.buttons["更换"].tap()
            let updated = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", "感受手与桌面的接触"),
                                                    object: element("companion.invitation"))
            XCTAssertEqual(XCTWaiter.wait(for: [updated], timeout: 10), .completed)
            XCTAssertEqual(element("companion.endsAt").label, endLabel)
        }
        let payload: [String: Any] = [
            "originalInvitation": original,
            "visibleInvitation": element("companion.invitation").label,
            "observedAfterUpdate": Date().timeIntervalSince1970,
            "requestedAfter": before.timeIntervalSince1970,
            "requestedBefore": after.timeIntervalSince1970,
            "expectedCapAfter": before.addingTimeInterval(8 * 3600).timeIntervalSince1970,
            "expectedCapBefore": after.addingTimeInterval(8 * 3600).timeIntervalSince1970,
            "endLabel": endLabel
        ]
        let data = try JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted, .sortedKeys])
        let info = XCTAttachment(data: data, uniformTypeIdentifier: "public.json")
        info.name = "soak-start-window.json"
        info.lifetime = .keepAlways
        add(info)
        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 1)
        let top = system.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.005))
        top.press(forDuration: 0.1, thenDragTo: system.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.85)))
        Thread.sleep(forTimeInterval: 1.5)
        let prompt = system.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "实时活动")).firstMatch
        if prompt.exists {
            let allow = system.buttons["允许"]
            if allow.exists { allow.tap(); Thread.sleep(forTimeInterval: 1) }
        }
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "soak-start-native-lockscreen"
        shot.lifetime = .keepAlways
        add(shot)
        app.terminate()
        // No end() request: the system owns the eight-hour lifecycle.
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }
}
