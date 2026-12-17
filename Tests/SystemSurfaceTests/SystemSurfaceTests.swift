import XCTest

/// Simulator-only integration probes for system-owned surfaces.
/// Lifecycle assertions are strict. Gesture captures are evidence for inspection;
/// a screenshot filename alone is never evidence that a system layout appeared.
@MainActor
final class SystemSurfaceTests: XCTestCase {
    private var app: XCUIApplication!
    private var springboard: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication(bundleIdentifier: "com.local.cikemindfulness")
        springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        app.launchArguments = ["--ui-testing", "--reset-state", "--skip-onboarding",
                               "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDownWithError() throws {
        // A failed integration probe must not leave an eight-hour activity behind.
        if let testRun, testRun.failureCount > 0 {
            capture("system-failure")
        }
        app.open(URL(string: "cikemindfulness://companion")!)
        let end = appElement("companion.end")
        // Native List rows are lazy at accessibility sizes; look for the
        // active row before deciding there is nothing to clean up.
        revealAnyCompanionControl()
        if end.waitForExistence(timeout: 5), revealInApp(end) { end.tap() }
        app.terminate()
        XCUIDevice.shared.press(.home)
        app = nil
        springboard = nil
    }

    func testReplacingThePinnedInvitationFromPracticeKeepsTheOriginalDeadline() throws {
        app.launch()
        appElement("home.choose").tap()
        appElement("home.feeling.tense").tap()
        appElement("home.choose.done").tap()
        appElement("home.companion").tap()
        endRecoveredActivityIfPresent()
        let start = appElement("companion.start")
        try XCTSkipUnless(start.isEnabled, "Simulator does not authorize Live Activities.")
        XCTAssertEqual(appElement("companion.invitation").label, "留意双手被托住的感觉")
        start.tap()
        let deadline = appElement("companion.endsAt")
        XCTAssertTrue(deadline.waitForExistence(timeout: 8))
        let originalEnd = deadline.label
        appElement("sheet.done").tap()
        app.tabBars.buttons["练习"].tap()
        appElement("practice.hands-contact").tap()
        appElement("session.next").tap()
        let cue = appElement("session.anchor").label
        appElement("session.more").tap()
        appElement("session.companion").tap()
        let change = appElement("companion.replace")
        XCTAssertTrue(change.waitForExistence(timeout: 8))
        change.tap()
        app.alerts.buttons["取消"].tap()
        XCTAssertEqual(appElement("companion.invitation").label, "留意双手被托住的感觉")
        XCTAssertEqual(deadline.label, originalEnd)
        change.tap()
        app.alerts.buttons["更换"].tap()
        let updated = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", "感受手与桌面的接触"),
                                                object: appElement("companion.invitation"))
        XCTAssertEqual(XCTWaiter.wait(for: [updated], timeout: 8), .completed)
        XCTAssertFalse(change.exists)
        XCTAssertFalse(appElement("companion.error").exists)
        XCTAssertEqual(deadline.label, originalEnd)
        capture("companion-updated-in-practice")
        appElement("session.detail.close").tap()
        XCTAssertEqual(appElement("session.anchor").label, cue)
        app.terminate()
        app.launchArguments.removeAll { $0 == "--reset-state" }
        app.launch()
        appElement("home.companion").tap()
        XCTAssertTrue(deadline.waitForExistence(timeout: 8))
        XCTAssertEqual(deadline.label, originalEnd)
        XCTAssertEqual(appElement("companion.invitation").label, "感受手与桌面的接触")
        appElement("companion.openPractice").tap()
        XCTAssertTrue(appElement("session.anchor").waitForExistence(timeout: 8))
        XCTAssertEqual(appElement("session.anchor").label, "把手放在方便的位置，留意一处接触的感觉。")
    }

    func testCompanionKeepsItsPinnedInvitationAcrossFamilyChangesAndRelaunch() throws {
        app.launch()
        appElement("home.choose").tap()
        let hands = appElement("home.family.hands")
        XCTAssertTrue(revealInApp(hands))
        let pinHands = !hands.isSelected
        let pinnedFamily = pinHands ? hands : appElement("home.family.feet")
        let otherFamily = pinHands ? appElement("home.family.feet") : hands
        let pinned = pinHands ? "感受手与桌面的接触" : "感受脚下的一点支撑"
        XCTAssertTrue(revealInApp(pinnedFamily))
        pinnedFamily.tap()
        let originalAnchor = pinHands ? "把手放在方便的位置，留意一处接触的感觉。" : "让身体坐稳，感觉脚底或大腿下的支撑。"
        appElement("home.companion").tap()
        endRecoveredActivityIfPresent()
        XCTAssertTrue(app.staticTexts[pinned].waitForExistence(timeout: 5))
        let start = appElement("companion.start")
        let end = appElement("companion.end")
        try XCTSkipUnless(start.isEnabled, "Simulator does not authorize Live Activities.")
        let earliestEnd = Date.now.addingTimeInterval(8 * 60 * 60)
        start.tap()
        XCTAssertTrue(end.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts[pinned].waitForExistence(timeout: 5))
        let endsAt = appElement("companion.endsAt")
        XCTAssertTrue(endsAt.exists)
        let originalEndLabel = endsAt.label
        let latestEnd = Date.now.addingTimeInterval(8 * 60 * 60)
        let endStyle = Date.FormatStyle.dateTime.month().day().hour().minute().locale(Locale(identifier: "zh_CN"))
        XCTAssertTrue([earliestEnd, latestEnd].contains { originalEndLabel.contains($0.formatted(endStyle)) },
                      "The end label must identify the local calendar day and time: \(originalEndLabel)")
        attachText("companion-end-label", originalEndLabel)
        capture("companion-end-date-and-time")
        appElement("sheet.done").tap()

        appElement("home.choose").tap()
        XCTAssertTrue(revealInApp(otherFamily))
        otherFamily.tap()
        appElement("home.companion").tap()
        XCTAssertTrue(end.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts[pinned].exists)
        let open = appElement("companion.openPractice")
        XCTAssertTrue(revealInApp(open))
        open.tap()
        XCTAssertTrue(appElement("session.anchor").waitForExistence(timeout: 10))
        XCTAssertEqual(appElement("session.anchor").label, originalAnchor)
        appElement("session.close").tap()
        XCTAssertTrue(appElement("home.companion").waitForExistence(timeout: 10))
        appElement("home.companion").tap()
        XCTAssertTrue(end.waitForExistence(timeout: 10))
        XCTAssertEqual(endsAt.label, originalEndLabel)
        app.terminate()
        app.launchArguments.removeAll { $0 == "--reset-state" }
        app.launch()
        appElement("home.choose").tap()
        XCTAssertTrue(revealInApp(otherFamily))
        otherFamily.tap()
        appElement("home.companion").tap()
        XCTAssertTrue(end.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts[pinned].exists)
        XCTAssertEqual(endsAt.label, originalEndLabel)
        XCTAssertTrue(revealInApp(open))
        open.tap()
        XCTAssertTrue(appElement("session.anchor").waitForExistence(timeout: 10))
        XCTAssertEqual(appElement("session.anchor").label, originalAnchor)
        appElement("session.close").tap()
        XCTAssertTrue(appElement("home.companion").waitForExistence(timeout: 10))
        appElement("home.companion").tap()
        XCTAssertTrue(end.waitForExistence(timeout: 10))
        XCTAssertEqual(endsAt.label, originalEndLabel)
        end.tap()
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts[pinned].exists)
    }

    func testActualLiveActivityLifecycleAndSystemSurfaceCaptures() throws {
        app.open(URL(string: "cikemindfulness://companion")!)
        endRecoveredActivityIfPresent()
        let start = appElement("companion.start")
        XCTAssertTrue(revealInApp(start), "The native start control must be reachable by scrolling.")
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        guard start.isEnabled else {
            capture("activity-unavailable-in-this-simulator")
            attachText("Live Activity capability", app.debugDescription)
            throw XCTSkip("This simulator does not authorize Live Activities. Native start/end has not been validated.")
        }
        start.tap()
        let end = appElement("companion.end")
        XCTAssertTrue(revealInApp(end), "The native active companion control must be reachable by scrolling.")
        XCTAssertTrue(end.waitForExistence(timeout: 15), "ActivityKit request must produce an active native companion, not merely a button animation.")
        XCTAssertTrue(appElement("companion.status").label.contains("陪伴已开启"))
        XCTAssertFalse(appElement("companion.error").exists)
        capture("activity-01-request-succeeded-app")

        XCUIDevice.shared.press(.home)
        settle()
        capture("activity-02-home-compact-candidate")
        attachText("Home accessibility tree while activity is active", springboard.debugDescription)
        let compactExposed = hasSystemText("此刻正念陪伴", timeout: 3)
        attachText("Compact observation", compactExposed
                   ? "SpringBoard exposed the Live Activity accessibility label 此刻正念陪伴. Inspect the home capture for its actual compact/minimal layout."
                   : "The app confirmed an active ActivityKit session, but SpringBoard did not expose its compact accessibility label. Inspect the capture; compact visibility is unconfirmed by automation.")

        // Public XCTest coordinate gesture on the Dynamic Island region of an
        // iPhone 16 Pro. No private device event or host keyboard shortcut.
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.035))
            .press(forDuration: 1.4)
        settle()
        capture("activity-03-island-long-press-result")
        attachText("Island long-press accessibility tree", springboard.debugDescription)
        let expandedExposed = hasSystemText("轻点，留在这里", timeout: 3)
        attachText("Expanded observation", expandedExposed
                   ? "The system accessibility tree exposed expanded-only text 轻点，留在这里 after long-press. Inspect the capture for geometry and truncation."
                   : "Expanded-only text was not exposed after the public long-press gesture. This capture records the attempt; expanded presentation is not asserted to have passed.")

        XCUIDevice.shared.press(.home)
        revealNotificationCenter()
        capture("activity-04-notification-center-lockscreen-host-candidate")
        attachText("Notification Center accessibility tree", springboard.debugDescription)
        // iOS asks once inside the activity card. Accept only this app's
        // Live Activity prompt, then inspect the normal authorized card.
        if hasSystemText("允许此刻正念的实时活动", timeout: 1),
           let allow = firstSystemElement(labels: ["允许", "Allow"], timeout: 2) {
            allow.tap()
            settle()
            capture("activity-04b-authorized-lockscreen-card")
            attachText("Authorized lock-screen activity tree", springboard.debugDescription)
        }
        let lockCardExposed = hasSystemText("陪伴至", timeout: 3)
        attachText("Lock-screen host observation", lockCardExposed
                   ? "The system exposed the Live Activity lock-screen card text 陪伴至 in Notification Center. This is the simulator lock-screen host, not a hardware-locked phone test."
                   : "Notification Center was requested, but the Live Activity lock-screen card was not identified by accessible text. Inspect the capture; lock-screen card visibility is unconfirmed by automation.")

        app.activate()
        XCTAssertTrue(revealInApp(end), "The active companion must remain reachable after foreground return.")
        XCTAssertTrue(end.waitForExistence(timeout: 10), "The same activity must remain active after leaving and returning to the app.")
        end.tap()
        XCTAssertTrue(revealInApp(start), "Ending companionship must restore a reachable start control.")
        XCTAssertTrue(start.waitForExistence(timeout: 15), "Ending the real activity must restore the inactive start affordance.")
        XCTAssertFalse(end.exists)
        capture("activity-05-ended-app")
        XCUIDevice.shared.press(.home)
        settle()
        capture("activity-06-home-after-end")
        attachText("Lifecycle result", "The real app requested an ActivityKit activity, recovered its active state after foreground return, and ended it. Compact, expanded, and lock-screen observations are reported separately above; a lifecycle pass does not certify unobserved surfaces.")
    }

    func testExploreActualAccessoryWidgetPlacementThroughSystemUI() throws {
        // Opening the installed app lets WidgetKit discover its embedded extension.
        // This scenario intentionally uses the genuine wallpaper/widget picker UI.
        app.launch()
        XCTAssertTrue(appElement("home.start").waitForExistence(timeout: 10))
        XCUIDevice.shared.press(.home)
        revealNotificationCenter()
        capture("widget-01-notification-center-entry")
        attachText("Widget placement initial system tree", springboard.debugDescription)
        if installedAccessory.exists && !springboard.buttons["posterboard-customize-button"].exists {
            capture("widget-already-installed-in-lockscreen")
            return
        }

        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.43))
            .press(forDuration: 1.6)
        settle()
        capture("widget-02-wallpaper-long-press-result")
        attachText("Wallpaper long-press system tree", springboard.debugDescription)
        guard let customize = firstSystemElement(labels: ["Customize", "自定", "自定义"], timeout: 5) else {
            throw XCTSkip("The simulator did not expose wallpaper customization through Notification Center. Actual accessory placement remains unverified; screenshots and trees preserve the attempt.")
        }
        customize.tap()
        settle()
        capture("widget-03-customization-choice")
        attachText("Customization choice system tree", springboard.debugDescription)

        if let lockScreen = firstSystemElement(labels: ["Lock Screen", "锁定屏幕", "锁屏"], timeout: 3) {
            lockScreen.tap()
            settle()
        }
        capture("widget-04-lockscreen-editor-candidate")
        attachText("Lock-screen editor system tree", springboard.debugDescription)

        if let addWidgets = firstSystemElement(labels: ["Add Widgets", "ADD WIDGETS", "添加小组件", "添加小部件"], timeout: 4) {
            addWidgets.tap()
        } else {
            // On iOS27 the visible reticle is reported non-hittable even though
            // its native screenshot and accessibility frame agree. Use a public
            // coordinate tap at that observed button's center, then verify picker.
            let reticle = springboard.buttons.matching(identifier: "grouped-widgets-reticle-view").firstMatch
            guard reticle.exists, !reticle.frame.isEmpty else {
                throw XCTSkip("Customization opened, but no accessory reticle was found. Placement remains unverified.")
            }
            reticle.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
        settle()
        capture("widget-05-genuine-accessory-picker")
        attachText("Accessory picker system tree", springboard.debugDescription)

        var appEntry = firstSystemElement(labels: ["此刻正念", "NowMindful"], timeout: 3)
        for _ in 0..<6 where appEntry == nil {
            springboard.swipeUp()
            appEntry = firstSystemElement(labels: ["此刻正念", "NowMindful"], timeout: 1)
        }
        guard let appEntry else {
            capture("widget-06-app-not-listed")
            attachText("Accessory picker after scrolling", springboard.debugDescription)
            throw XCTSkip("The genuine accessory picker did not expose 此刻正念. Widget registration/placement remains unverified.")
        }
        appEntry.tap()
        settle()
        capture("widget-06-nowmindful-accessory-gallery")
        attachText("NowMindful accessory gallery system tree", springboard.debugDescription)
        // The native extension declares kind MindfulInvitation, display name 此刻的邀请.
        // An accessibility-exposed widget preview can be tapped without private prefs.
        let previews = springboard.buttons.matching(
            NSPredicate(format: "label CONTAINS %@ AND (value CONTAINS %@ OR value CONTAINS %@)",
                        "此刻正念", "矩形", "Rectangular")
        )
        let preview = previews.allElementsBoundByIndex.first { $0.isHittable }
        guard let preview else {
            throw XCTSkip("The native gallery was opened, but no accessible preview could be identified for insertion. Actual placement is unverified; gallery screenshot is genuine.")
        }
        preview.tap()
        settle()
        capture("widget-07-after-preview-insertion-attempt")
        attachText("After widget insertion attempt", springboard.debugDescription)
        if let close = firstSystemElement(labels: ["Close", "关闭"], timeout: 2) { close.tap() }
        // Closing the app-specific gallery reveals the general widget picker.
        // Dismiss that native sheet using its observed grabber before saving.
        let grabber = springboard.buttons.matching(NSPredicate(format: "label IN %@", ["表单控制柄", "Sheet Grabber"])).firstMatch
        if grabber.waitForExistence(timeout: 2) {
            grabber.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                .press(forDuration: 0.1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)))
            settle()
        }
        if let done = firstSystemElement(labels: ["Done", "完成"], timeout: 3) {
            done.tap()
            settle()
        }
        leaveWallpaperSwitcherIfPresent()
        capture("widget-08-after-editor-done-attempt")
        attachText("Final widget placement system tree", springboard.debugDescription)
        if firstSystemElement(labels: ["Done", "完成", "Add Widgets", "添加小组件", "Customize", "自定"], timeout: 1) != nil {
            throw XCTSkip("Wallpaper/widget editing controls remain visible. The gallery or editor may still be open, so actual placement is not certified.")
        }
        guard installedAccessory.waitForExistence(timeout: 3) else {
            throw XCTSkip("The picker and insertion gesture ran, but the final accessory was not identified in the system host. Review native captures before reporting placement.")
        }
        attachText("Widget observation", "The system host exposed a 此刻正念 accessory accessibility label after native picker insertion. Inspect the final screenshot to confirm the editor is dismissed and the widget is actually placed; this is not a physical-phone lock-screen test.")
    }

    func testInstalledAccessoryOpensPracticeAndSurvivesAppTermination() throws {
        app.launch()
        XCTAssertTrue(appElement("home.start").waitForExistence(timeout: 10))
        XCUIDevice.shared.press(.home)
        revealNotificationCenter()
        leaveWallpaperSwitcherIfPresent()
        guard installedAccessory.waitForExistence(timeout: 5) else {
            capture("widget-installed-precondition-missing")
            throw XCTSkip("Run the native accessory placement scenario first; no installed widget is currently visible.")
        }
        capture("widget-09-installed-lockscreen")
        attachText("Installed accessory host tree", springboard.debugDescription)
        installedAccessory.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(appElement("session.close").waitForExistence(timeout: 12), "The actual system widget must open a practice.")
        capture("widget-10-opened-actual-practice")
        appElement("session.close").tap()
        app.terminate()
        XCUIDevice.shared.press(.home)
        revealNotificationCenter()
        XCTAssertTrue(installedAccessory.waitForExistence(timeout: 5), "The lock-screen widget must remain after its app process terminates.")
        capture("widget-11-persists-with-app-terminated")
    }

    private var installedAccessory: XCUIElement {
        springboard.buttons.matching(identifier: "com.local.cikemindfulness.widgets:MindfulInvitation").firstMatch
    }

    private func leaveWallpaperSwitcherIfPresent() {
        if springboard.buttons["posterboard-customize-button"].exists {
            let wallpaper = springboard.cells.matching(NSPredicate(format: "identifier BEGINSWITH %@", "posterboard-posteruuid-")).firstMatch
            if wallpaper.exists {
                wallpaper.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)).tap()
                settle()
            }
        }
    }

    private func appElement(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    private func endRecoveredActivityIfPresent() {
        let start = appElement("companion.start")
        let end = appElement("companion.end")
        revealAnyCompanionControl()
        let ready = NSPredicate { _, _ in start.exists || end.exists }
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: ready, object: nil)], timeout: 10), .completed)
        if end.exists {
            XCTAssertTrue(revealInApp(end))
            end.tap()
            XCTAssertTrue(revealInApp(start))
            XCTAssertTrue(start.waitForExistence(timeout: 10))
        }
    }

    private func revealAnyCompanionControl() {
        let start = appElement("companion.start")
        let end = appElement("companion.end")
        for _ in 0..<10 {
            if start.exists || end.exists { return }
            app.swipeUp()
        }
    }

    @discardableResult
    private func revealInApp(_ element: XCUIElement) -> Bool {
        for _ in 0..<10 {
            if element.exists && element.isHittable { return true }
            app.swipeUp()
        }
        return element.exists && element.isHittable
    }

    private func revealNotificationCenter() {
        settle()
        let top = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.005))
        let lower = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.85))
        top.press(forDuration: 0.1, thenDragTo: lower)
        settle()
    }

    private func firstSystemElement(labels: [String], timeout: TimeInterval) -> XCUIElement? {
        let predicate = NSPredicate(format: "label IN %@", labels)
        let matches = springboard.descendants(matching: .any).matching(predicate)
        guard matches.firstMatch.waitForExistence(timeout: timeout) else { return nil }
        // The wallpaper editor exposes both the backing reticle and the front
        // button with the same label. Choose the visible interactive instance.
        return matches.allElementsBoundByIndex.first { $0.isHittable }
    }

    private func hasSystemText(_ text: String, timeout: TimeInterval) -> Bool {
        springboard.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS %@", text)
        ).firstMatch.waitForExistence(timeout: timeout)
    }

    private func settle() { Thread.sleep(forTimeInterval: 1.5) }

    private func capture(_ name: String) {
        XCTContext.runActivity(named: name) { activity in
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = name
            screenshot.lifetime = .keepAlways
            activity.add(screenshot)
        }
    }

    private func attachText(_ name: String, _ text: String) {
        XCTContext.runActivity(named: name) { activity in
            let attachment = XCTAttachment(string: text)
            attachment.name = name
            attachment.lifetime = .keepAlways
            activity.add(attachment)
        }
    }
}
