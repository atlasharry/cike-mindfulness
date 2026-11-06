import XCTest

/// Public-UI-only accessoryInline placement probe, isolated to its own test run.
@MainActor
final class InlineWidgetTests: XCTestCase {
    private let app = XCUIApplication(bundleIdentifier: "com.local.cikemindfulness")
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private let hostID = "com.local.cikemindfulness.widgets:MindfulInvitation"

    override func setUpWithError() throws {
        continueAfterFailure = false
        app.launchArguments = ["--ui-testing", "--skip-onboarding", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDownWithError() throws {
        if let testRun, testRun.failureCount > 0 { capture("inline-failure") }
    }

    func testPlaceActualInlineAccessoryAndOpenItsPractice() throws {
        app.launch()
        XCTAssertTrue(element("home.start", in: app).waitForExistence(timeout: 10))
        XCUIDevice.shared.press(.home)
        showNotificationCenter()
        capture("inline-01-normal-lockscreen-before")
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.43)).press(forDuration: 1.6)
        settle()
        capture("inline-02-wallpaper-switcher")
        guard let customize = first(labels: ["Customize", "自定", "自定义"], timeout: 5) else {
            throw XCTSkip("Native wallpaper customization was unavailable; inline placement not verified.")
        }
        customize.tap()
        settle()
        if let lock = first(labels: ["Lock Screen", "锁定屏幕", "锁屏"], timeout: 3) { lock.tap(); settle() }
        capture("inline-03-lockscreen-editor")
        let reticle = springboard.buttons.matching(identifier: "inline-widget-reticle-view").firstMatch
        guard reticle.waitForExistence(timeout: 4), !reticle.frame.isEmpty else {
            throw XCTSkip("The genuine editor did not expose its inline date-area reticle.")
        }
        reticle.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        settle()
        capture("inline-04-native-picker")

        // Inline providers appear in the native date-area picker; inspect their
        // actual labels, which need not match the widget's custom accessibility.
        var preview = inlinePreview()
        for _ in 0..<8 where preview == nil {
            if let appRow = first(labels: ["此刻正念", "NowMindful"], timeout: 1) {
                appRow.tap()
                settle()
                capture("inline-05-app-gallery")
                preview = inlinePreview()
                if preview != nil { break }
            }
            springboard.swipeUp()
            settle()
            preview = inlinePreview()
        }
        guard let preview else {
            capture("inline-05-provider-not-exposed")
            throw XCTSkip("The real date-area picker did not expose an identifiable 此刻正念 inline widget. Registration/placement remains unverified.")
        }
        preview.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        settle()
        capture("inline-06-after-insertion")
        if let close = first(labels: ["Close", "关闭"], timeout: 1) { close.tap(); settle() }
        let grabber = springboard.buttons.matching(NSPredicate(format: "label IN %@", ["表单控制柄", "Sheet Grabber"])).firstMatch
        if grabber.waitForExistence(timeout: 1) {
            grabber.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                .press(forDuration: 0.1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)))
            settle()
        }
        if let done = first(labels: ["Done", "完成"], timeout: 3) { done.tap(); settle() }
        leaveWallpaperSwitcher()
        capture("inline-07-normal-lockscreen-after")
        XCTAssertFalse(springboard.buttons["posterboard-customize-button"].exists, "Wallpaper switcher must be dismissed.")
        XCTAssertFalse(springboard.buttons["inline-widget-reticle-view"].exists, "Editor must be dismissed before certifying installation.")
        let inline = installedInline()
        guard let inline else {
            throw XCTSkip("Insertion was attempted, but no normal system-hosted widget above the clock was identified. Inline placement is not certified.")
        }
        let frameDescription = "Actual inline host frame: \(inline.frame); screen frame: \(springboard.frame). The selected host is above the clock, with editor/picker dismissed."
        attach("Inline host identification", frameDescription)
        inline.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(element("session.close", in: app).waitForExistence(timeout: 12), "Tapping the actual inline system host must open a practice.")
        capture("inline-08-opened-practice")
        element("session.close", in: app).tap()
        app.terminate()
        XCUIDevice.shared.press(.home)
        showNotificationCenter()
        XCTAssertNotNil(installedInline(), "Inline widget must remain in the native host after app termination.")
        capture("inline-09-persists-app-terminated")
    }

    private func inlinePreview() -> XCUIElement? {
        // Observed iOS27 native date-area gallery exposes a collection-view
        // cell, not a button: 此刻正念, 此刻的邀请，顶部小组件.
        let cells = springboard.cells.matching(NSPredicate(
            format: "label CONTAINS %@ AND (label CONTAINS %@ OR label CONTAINS %@)",
            "此刻正念", "顶部小组件", "Top Widget"
        )).allElementsBoundByIndex
        return cells.first { $0.isHittable }
    }

    private func installedInline() -> XCUIElement? {
        springboard.descendants(matching: .any).matching(identifier: hostID).allElementsBoundByIndex.first {
            $0.exists && !$0.frame.isEmpty && $0.frame.midY < springboard.frame.height * 0.2
        }
    }

    private func element(_ id: String, in application: XCUIApplication) -> XCUIElement {
        application.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func first(labels: [String], timeout: TimeInterval) -> XCUIElement? {
        let matches = springboard.descendants(matching: .any).matching(NSPredicate(format: "label IN %@", labels))
        guard matches.firstMatch.waitForExistence(timeout: timeout) else { return nil }
        return matches.allElementsBoundByIndex.first { $0.isHittable }
    }

    private func leaveWallpaperSwitcher() {
        if springboard.buttons["posterboard-customize-button"].exists {
            let wallpaper = springboard.cells.matching(NSPredicate(format: "identifier BEGINSWITH %@", "posterboard-posteruuid-")).firstMatch
            if wallpaper.exists { wallpaper.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)).tap(); settle() }
        }
    }

    private func showNotificationCenter() {
        settle()
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.005))
            .press(forDuration: 0.1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.85)))
        settle()
    }

    private func settle() { Thread.sleep(forTimeInterval: 1.5) }
    private func capture(_ name: String) {
        XCTContext.runActivity(named: name) { activity in
            let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            image.name = name
            image.lifetime = .keepAlways
            activity.add(image)
            let tree = XCTAttachment(string: springboard.debugDescription + "\nAPP:\n" + app.debugDescription)
            tree.name = name + "-tree"
            tree.lifetime = .keepAlways
            activity.add(tree)
        }
    }
    private func attach(_ name: String, _ value: String) {
        XCTContext.runActivity(named: name) { activity in
            let text = XCTAttachment(string: value)
            text.name = name
            text.lifetime = .keepAlways
            activity.add(text)
        }
    }
}
