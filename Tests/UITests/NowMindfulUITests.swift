import XCTest

/// Acceptance of the shipped, untimed v2 experience on a real native UI.
/// The UI-test suite isolates preferences/history; no timers or content are accelerated.
@MainActor
final class NowMindfulUITests: XCTestCase {
    private var app: XCUIApplication!
    private let handAnchor = "把手放在方便的位置，留意一处接触的感觉。"
    private let handSupport = "温、凉、模糊都可以。走神了，再回到这里。"

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication(bundleIdentifier: "com.local.cikemindfulness")
    }

    override func tearDownWithError() throws {
        if let testRun, testRun.failureCount > 0, app.state == .runningForeground {
            capture("failure-\(name)")
            attachText(app.debugDescription, name: "failure-accessibility-tree")
        }
        app.terminate()
        app = nil
    }

    func testLibraryFallbackFamilyFiltersAndSightPractice() {
        launch()
        tab("练习")
        require("library.favorites").tap()
        require("library.family").tap()
        XCTAssertTrue(require("library.family.all").isSelected)

        let expectsFallback = ProcessInfo.processInfo.environment["CIKE_EXPECT_FALLBACK"] == "1"
        for family in ["hands", "feet", "sound", "sight", "breath", "emotion"] {
            XCTAssertEqual(element("library.family.\(family)").exists,
                           !expectsFallback || family == "sight",
                           "Family choices must follow the catalog even when favorites are empty: \(family)")
        }
        capture(expectsFallback ? "library-fallback-family-choices" : "library-healthy-family-choices")
        require("library.family.sight").tap()
        XCTAssertTrue(require("library.family").label.contains("目光"))
        XCTAssertEqual(require("library.favorites").value as? String, "1")
        XCTAssertTrue(app.staticTexts["把用得上的留在这里"].exists)

        require("library.favorites").tap()
        let practiceID = expectsFallback ? "sight-here" : "sight-color"
        require("practice.\(practiceID)").tap()
        let expectedAnchor = expectsFallback
            ? "看看眼前一样东西，留意其中的一点颜色。"
            : "看看屏幕旁一件物品，留意其中的一块颜色。"
        XCTAssertEqual(require("session.anchor").label, expectedAnchor)
        XCTAssertTrue(require("session.close").isHittable)
        require("session.favorite").tap()
        require("session.close").tap()
        require("library.favorites").tap()
        XCTAssertTrue(require("library.family").label.contains("目光"))
        XCTAssertTrue(require("practice.\(practiceID)").isHittable)
    }

    func testWidgetGuideKeepsVoiceOverFocusedOnInstructions() {
        launch(extraArguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL"])
        requireReachable("home.companion").tap()
        requireReachable("companion.widgetGuide").tap()
        let guide = app.scrollViews["guide.widget"]
        XCTAssertTrue(guide.waitForExistence(timeout: 5))
        let instructions = requireReachable("widgetGuide.instructions")
        XCTAssertTrue(instructions.isHittable)
        XCTAssertTrue(instructions.label.contains("长按锁屏"))
        capture("widget-guide-accessibility-content")
        attachText(guide.debugDescription, name: "widget-guide-accessibility-tree")
        XCTAssertEqual(guide.images.count, 0,
                       "The decorative guide icon must not add a VoiceOver stop before the instructions.")
    }

    func testClearHistoryIsAvailableOnlyWhileRecordsExist() {
        launch()
        tab("设置")
        XCTAssertFalse(requireReachable("settings.clearHistory").isEnabled)
        capture("empty-history-clear-disabled")

        openPracticeFromLibrary()
        require("session.favorite").tap()
        require("session.close").tap()
        tab("设置")
        XCTAssertTrue(requireReachable("settings.clearHistory").isEnabled)
        requireReachable("settings.clearHistory").tap()
        let confirmClear = app.buttons["清空记录"]
        XCTAssertTrue(confirmClear.waitForExistence(timeout: 5))
        let cancel = app.buttons["取消"]
        if cancel.exists {
            cancel.tap()
        } else {
            // iOS 27 presents a popover without a separate Cancel button.
            // Tap the visible tab bar outside it to dismiss without deleting.
            app.tabBars.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
        let dismissed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: confirmClear)
        XCTAssertEqual(XCTWaiter.wait(for: [dismissed], timeout: 3), .completed)
        XCTAssertTrue(requireReachable("settings.clearHistory").isEnabled)
        openHistory()
        XCTAssertEqual(historyRows.count, 1)
        require("sheet.done").tap()

        requireReachable("settings.clearHistory").tap()
        app.buttons["清空记录"].tap()
        XCTAssertFalse(requireReachable("settings.clearHistory").isEnabled)
        openHistory()
        XCTAssertEqual(historyRows.count, 0)
        require("sheet.done").tap()
        tab("练习")
        require("library.favorites").tap()
        XCTAssertTrue(require("practice.hands-contact").exists)
    }

    func testReturningThroughSamePracticeLinkPreservesReadingAndMotionChoices() {
        launch()
        openPracticeFromLibrary()
        require("session.more").tap()
        require("session.toggleMotion").tap()
        require("session.more").tap()
        require("session.toggleText").tap()
        require("session.showText")
        require("session.more").tap()
        require("session.sourcesButton").tap()
        require("session.sources")

        XCUIDevice.shared.press(.home)
        openTrueWarmURL("cikemindfulness://practice/hands-contact")
        XCTAssertTrue(require("session.showText").isHittable)
        XCTAssertFalse(element("session.sources").exists)
        require("session.more").tap()
        let motion = require("session.toggleMotion")
        XCTAssertEqual(motion.label, "让画面继续")
        motion.tap()
        require("session.close").tap()
        openHistory()
        XCTAssertEqual(historyRows.count, 1)
    }

    func testResetRestoresTheFullLibraryAfterUsingFavoriteAndFamilyFilters() {
        launch()
        tab("练习")
        require("library.family").tap()
        require("library.family.hands").tap()
        require("library.favorites").tap()
        XCTAssertFalse(element("practice.hands-contact").exists)

        tab("设置")
        requireReachable("settings.reset").tap()
        if app.buttons["取消"].exists {
            app.buttons["取消"].tap()
        } else {
            require("PopoverDismissRegion").tap()
        }
        tab("练习")
        XCTAssertFalse(element("practice.hands-contact").exists,
                       "Cancelling a reset keeps the current filters.")
        tab("设置")
        requireReachable("settings.reset").tap()
        app.buttons["还原全部"].tap()
        require("onboarding.start").tap()
        require("home.start")
        tab("练习")

        let all = require("library.family")
        XCTAssertTrue(all.label.contains("全部练习"), all.label)
        XCTAssertEqual(require("library.favorites").value as? String, "0")
        XCTAssertTrue(require("practice.hands-contact").exists)
        let feet = requireReachable("practice.feet-ground")
        feet.tap()
        XCTAssertTrue(require("session.close").isHittable)
    }

    func testUnknownPracticeLinkKeepsOnboardingAndCurrentVisit() {
        launch(skipOnboarding: false)
        require("onboarding.start")
        openTrueWarmURL("cikemindfulness://practice/missing-practice")
        XCTAssertTrue(app.alerts["暂时无法打开"].waitForExistence(timeout: 5))
        app.alerts.buttons["好"].tap()
        XCTAssertTrue(require("onboarding.start").isHittable)
        app.terminate()
        launch(reset: false, skipOnboarding: false)
        require("onboarding.start")
        openTrueWarmURL("cikemindfulness://practice/hands-contact")
        assertHandCue()
        openTrueWarmURL("cikemindfulness://practice/missing-practice")
        XCTAssertTrue(app.alerts["暂时无法打开"].waitForExistence(timeout: 5))
        app.alerts.buttons["好"].tap()
        assertHandCue()

        require("session.more").tap()
        require("session.toggleText").tap()
        require("session.guidance").tap()
        require("session.guidance.content")
        openTrueWarmURL("cikemindfulness://practice/missing-practice")
        XCTAssertTrue(app.alerts["暂时无法打开"].waitForExistence(timeout: 5))
        app.alerts.buttons["好"].tap()
        require("session.detail.close").tap()
        XCTAssertTrue(require("session.showText").isHittable)
        require("session.close").tap()
        openHistory()
        XCTAssertEqual(historyRows.count, 1)
    }

    func testBreathingFeedbackCanBeChangedWithoutLeavingThePractice() {
        launch()
        openTrueWarmURL("cikemindfulness://practice/breath-arrival")
        require("session.more").tap()
        let feedback = require("session.breathingHaptics")
        feedback.tap()
        require("session.close").tap()
        tab("设置")
        XCTAssertEqual(requireReachable("settings.breathingHaptics").value as? String, "1")
        XCTAssertEqual(require("settings.haptics").value as? String, "0")

        openTrueWarmURL("cikemindfulness://practice/breath-arrival")
        require("session.more").tap()
        require("session.breathingHaptics").tap()
        require("session.close").tap()
        app.terminate()
        launch(reset: false)
        tab("设置")
        XCTAssertEqual(requireReachable("settings.breathingHaptics").value as? String, "0")
    }

    func testMaximumTypeKeepsLibraryFiltersReadableAndUsable() {
        launch(extraArguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        tab("练习")
        let family = require("library.family")
        let favorites = require("library.favorites")
        XCTAssertTrue(family.isHittable && favorites.isHittable)
        XCTAssertLessThanOrEqual(family.frame.maxY, favorites.frame.minY)
        XCTAssertLessThanOrEqual(favorites.frame.maxX, app.frame.maxX)
        capture("library-maximum-type-filters")
        family.tap()
        require("library.family.hands").tap()
        favorites.tap()
        let browse = app.buttons["看看全部练习"]
        reveal(browse)
        XCTAssertTrue(browse.isHittable)
        browse.tap()
        let hands = requireReachable("practice.hands-contact")
        hands.tap()
        assertHandCue()
    }

    func testHistoryDatesIncludeTheYearAtMaximumTextSize() {
        launch(extraArguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        openPracticeFromLibrary()
        require("session.close").tap()
        openHistory()
        let row = historyRows.element(boundBy: 0)
        XCTAssertTrue(row.waitForExistence(timeout: 8))
        let year = String(Calendar.current.component(.year, from: Date()))
        XCTAssertTrue(row.label.contains(year), "History must distinguish years: " + row.label)
        reveal(row)
        capture("history-complete-date-maximum-type")
        row.tap()
        assertHandCue()
    }

    func testLargeTextExplainsPausedBreathArtworkUntilTextIsHidden() {
        launch(extraArguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        openTrueWarmURL("cikemindfulness://practice/breath-arrival")
        require("session.more").tap()
        XCTAssertTrue(require("session.motionUnavailable").label.contains("大字阅读"))
        XCTAssertFalse(element("session.toggleMotion").exists)
        XCTAssertTrue(require("session.breathingHaptics").isEnabled)
        capture("breath-large-type-motion-explanation")
        require("session.toggleText").tap()
        require("session.more").tap()
        XCTAssertFalse(element("session.motionUnavailable").exists)
        require("session.toggleMotion").tap()
        require("session.more").tap()
        XCTAssertEqual(require("session.toggleMotion").label, "让画面继续")
        require("session.toggleText").tap()
        require("session.more").tap()
        XCTAssertTrue(require("session.motionUnavailable").label.contains("大字阅读"))
        require("session.toggleText").tap()
        require("session.more").tap()
        XCTAssertEqual(require("session.toggleMotion").label, "让画面继续")
        require("session.toggleMotion").tap()
        require("session.close").tap()
    }

    func testDeletingOneRecentVisitPersistsAndKeepsItsFavorite() {
        launch()
        openPracticeFromLibrary()
        require("session.favorite").tap()
        require("session.close").tap()
        require("practice.hands-contact").tap()
        require("session.close").tap()
        openHistory()
        XCTAssertEqual(historyRows.count, 2)
        let newestID = historyRows.element(boundBy: 0).identifier
        let olderID = historyRows.element(boundBy: 1).identifier
        XCTAssertNotEqual(newestID, olderID)

        let older = element(olderID)
        older.swipeLeft()
        let deleteID = olderID.replacingOccurrences(of: "history.open.", with: "history.delete.")
        require(deleteID).tap()
        XCTAssertEqual(historyRows.count, 1)
        XCTAssertEqual(historyRows.element(boundBy: 0).identifier, newestID)

        app.terminate()
        launch(reset: false)
        openHistory()
        XCTAssertEqual(historyRows.count, 1)
        XCTAssertEqual(historyRows.element(boundBy: 0).identifier, newestID)
        historyRows.element(boundBy: 0).swipeLeft()
        require(newestID.replacingOccurrences(of: "history.open.", with: "history.delete.")).tap()
        XCTAssertTrue(app.staticTexts["用过的练习，会留在这里"].waitForExistence(timeout: 5))

        app.terminate()
        launch(reset: false)
        openHistory()
        XCTAssertEqual(historyRows.count, 0)
        require("sheet.done").tap()
        tab("练习")
        require("library.favorites").tap()
        XCTAssertTrue(require("practice.hands-contact").isHittable)
    }

    func testLibraryFamilyMenuShowsAndUpdatesItsSelectedChoice() {
        launch()
        tab("练习")
        require("library.family").tap()
        XCTAssertTrue(require("library.family.all").isSelected)
        XCTAssertFalse(require("library.family.hands").isSelected)
        require("library.family.hands").tap()
        require("practice.hands-contact")
        XCTAssertFalse(element("practice.feet-ground").exists)

        require("library.family").tap()
        XCTAssertTrue(require("library.family.hands").isSelected)
        XCTAssertFalse(require("library.family.all").isSelected)
        capture("library-current-family-selected")
        require("library.family.hands").tap()
        require("library.family").tap()
        XCTAssertTrue(require("library.family.hands").isSelected)
        require("library.family.all").tap()
        require("library.family").tap()
        XCTAssertTrue(require("library.family.all").isSelected)
        require("library.family.feet").tap()
        require("practice.feet-ground")
        XCTAssertFalse(element("practice.hands-contact").exists)
    }

    func testHomeOffersUsablePracticeChoicesWhenContentFallsBack() {
        launch()
        let choices = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "home.family."))
        if ProcessInfo.processInfo.environment["CIKE_EXPECT_FALLBACK"] == "1" {
            XCTAssertEqual(require("home.anchor").label, "看看眼前一样东西，留意其中的一点颜色。")
            XCTAssertEqual(choices.count, 0)
            XCTAssertFalse(app.staticTexts["换一个落点"].exists)
            capture("home-with-fallback-content")
        } else {
            XCTAssertEqual(choices.count, 6)
        }

        let initial = require("home.anchor").label
        require("home.start").tap()
        XCTAssertEqual(require("session.anchor").label, initial)
        require("session.close").tap()

        let identifiers = choices.allElementsBoundByIndex.map(\.identifier)
        for identifier in identifiers {
            let choice = require(identifier)
            choice.tap()
            XCTAssertTrue(choice.isSelected)
            let cue = require("home.anchor").label
            require("home.start").tap()
            XCTAssertEqual(require("session.anchor").label, cue)
            require("session.close").tap()
        }
    }

    func testEvidencePagesExplainUnavailableSources() {
        launch()
        tab("设置")
        requireReachable("settings.evidence").tap()
        require("guide.evidence")
        if ProcessInfo.processInfo.environment["CIKE_EXPECT_FALLBACK"] == "1" {
            XCTAssertTrue(require("evidence.sourcesUnavailable").isHittable)
            XCTAssertFalse(app.staticTexts["书籍、研究与指导"].exists)
            capture("fallback-evidence-state")
        } else {
            XCTAssertFalse(element("evidence.sourcesUnavailable").exists)
            let sources = app.staticTexts["书籍、研究与指导"]
            reveal(sources)
            XCTAssertTrue(sources.exists)
        }
        require("sheet.done").tap()
        tab("此刻")
        require("home.start").tap()
        require("session.more").tap()
        require("session.sourcesButton").tap()
        require("session.sources")
        XCTAssertTrue(app.staticTexts["依据与边界"].exists)
        if ProcessInfo.processInfo.environment["CIKE_EXPECT_FALLBACK"] == "1" {
            XCTAssertFalse(app.staticTexts["进一步了解"].exists)
            capture("fallback-practice-sources")
        } else {
            XCTAssertTrue(app.staticTexts["进一步了解"].exists)
        }
    }

    func testOriginalSourceLinkRemainsAvailable() {
        launch()
        tab("设置")
        requireReachable("settings.evidence").tap()
        require("guide.evidence")
        let source = app.staticTexts["一平方米的静心 · Real Happiness at Work"]
        reveal(source)
        XCTAssertTrue(source.isHittable)
        source.tap()
        XCTAssertTrue(app.navigationBars["来源详情"].waitForExistence(timeout: 5))
        XCTAssertTrue(requireReachable("source.openOriginal").isHittable)
        capture("original-source-link")
    }

    func testMixedCaseLinkActionsOpenTheirIntendedDestinations() {
        launch()
        openTrueWarmURL("CiKeMiNdFuLnEsS://PrAcTiCe/hands-contact")
        assertHandCue()
        require("session.close").tap()
        openTrueWarmURL("cikemindfulness://WIDGET-GUIDE")
        require("guide.widget")
        require("sheet.done").tap()
        openTrueWarmURL("cikemindfulness://Companion")
        XCTAssertTrue(require("companion.widgetGuide").isHittable)
        require("sheet.done").tap()
        openHistory()
        XCTAssertEqual(historyRows.count, 1)
    }

    func testEmptyHistoryCanOpenTheLibraryWithoutCreatingAVisit() {
        launch()
        openHistory()
        XCTAssertEqual(historyRows.count, 0)
        require("history.browse").tap()
        XCTAssertTrue(require("library.family").isHittable)
        XCTAssertTrue(app.tabBars.buttons["练习"].isSelected)
        openHistory()
        XCTAssertEqual(historyRows.count, 0)
        require("history.browse").tap()
        require("practice.hands-contact").tap()
        assertHandCue()
        require("session.close").tap()
        openHistory()
        let row = historyRows.element(boundBy: 0)
        let deleteID = row.identifier.replacingOccurrences(of: "history.open.", with: "history.delete.")
        row.swipeLeft()
        require(deleteID).tap()
        require("history.browse").tap()
        XCTAssertTrue(require("library.family").isHittable)
    }

    func testSavedFavoritesSurviveUnavailableBundledContent() {
        // Fixture runs install modified resources between the seed, unavailable and restored phases.
        let phase = ProcessInfo.processInfo.environment["CIKE_CATALOG_PHASE"] ?? "seed"
        launch(reset: phase == "seed")
        if phase == "seed" {
            openPracticeFromLibrary()
            require("session.favorite").tap()
            require("session.close").tap()
        }
        tab("练习")
        require("library.favorites").tap()
        if phase == "unavailable" {
            XCTAssertTrue(require("library.favoritesUnavailable").isHittable)
            XCTAssertFalse(app.staticTexts["在练习里轻点收藏，下次就容易找到了。"].exists)
            capture("saved-favorites-with-unavailable-content")
            app.buttons["看看全部练习"].tap()
            XCTAssertTrue(require("practice.sight-here").isHittable)
        } else {
            XCTAssertFalse(element("library.favoritesUnavailable").exists)
            require("practice.hands-contact").tap()
            XCTAssertEqual(require("session.favorite").value as? String, "已收藏")
        }
    }

    func testUnavailableHistoryEntryCanBeDeletedWithoutLosingItsFavorite() {
        // QA installs a resource-modified app between seed, unavailable and restored runs.
        let phase = ProcessInfo.processInfo.environment["CIKE_HISTORY_PHASE"] ?? "seed"
        launch(reset: phase == "seed")
        if phase == "seed" {
            openPracticeFromLibrary()
            require("session.favorite").tap()
            require("session.close").tap()
        }
        openHistory()
        if phase == "restored" {
            XCTAssertEqual(historyRows.count, 0)
            require("history.browse").tap()
            require("library.favorites").tap()
            require("practice.hands-contact").tap()
            XCTAssertEqual(require("session.favorite").value as? String, "已收藏")
            return
        }

        XCTAssertEqual(historyRows.count, 1)
        let row = historyRows.element(boundBy: 0)
        if phase == "unavailable" {
            XCTAssertFalse(row.isEnabled)
            XCTAssertTrue(row.label.contains("练习暂时不可用"), row.label)
            capture("unavailable-history-entry")
            let deleteID = row.identifier.replacingOccurrences(of: "history.open.", with: "history.delete.")
            row.swipeLeft()
            let remove = require(deleteID)
            XCTAssertTrue(remove.isEnabled)
            remove.tap()
            XCTAssertTrue(app.staticTexts["用过的练习，会留在这里"].waitForExistence(timeout: 5))
        } else {
            XCTAssertTrue(row.isEnabled)
            XCTAssertTrue(row.label.contains("手心的接触"), row.label)
        }
    }

    func testAOnboardingNeedsNoOptionalSetupAndPersists() {
        launch(skipOnboarding: false)
        let start = require("onboarding.start")
        reveal(start)
        capture("01-onboarding-optional-setup")
        start.tap()
        require("home.start")
        XCTAssertEqual(app.alerts.count, 0, "Entering must not request notification/account setup.")
        XCTAssertFalse(element("onboarding.start").exists)
        app.terminate()
        launch(reset: false, skipOnboarding: false)
        require("home.anchor")
        XCTAssertFalse(element("onboarding.skip").exists)
        capture("02-home-invitation-first")
    }

    func testBInvitationFamilyChoiceStableAndDoesNotCreateHistory() {
        launch()
        XCTAssertTrue(require("home.anchor").isHittable)
        XCTAssertTrue(require("home.support").isHittable)
        XCTAssertTrue(require("home.companion").isHittable, "Lockscreen help must be reachable in the first viewport.")
        let initialAnchor = require("home.anchor").label
        let initialSupport = require("home.support").label
        let families = ["hands", "feet", "sound", "sight", "breath", "emotion"]
        guard let initialFamily = families.first(where: { element("home.family.\($0)").isSelected }),
              let otherFamily = families.first(where: { $0 != initialFamily }) else {
            return XCTFail("Home must expose its selected family.")
        }
        require("home.family.\(otherFamily)").tap()
        let otherAnchor = require("home.anchor").label
        XCTAssertNotEqual(otherAnchor, initialAnchor)
        require("home.family.\(initialFamily)").tap()
        XCTAssertEqual(require("home.anchor").label, initialAnchor)
        XCTAssertEqual(require("home.support").label, initialSupport)
        require("home.family.\(otherFamily)").tap()
        XCTAssertEqual(require("home.anchor").label, otherAnchor)
        require("home.family.\(initialFamily)").tap()
        capture("03-home-original-family-restored")
        openHistory()
        XCTAssertEqual(historyRows.count, 0)
        XCTAssertTrue(app.staticTexts["用过的练习，会留在这里"].exists)
        capture("04-history-empty-after-home-selection")
        require("sheet.done").tap()
        tab("此刻")
        require("home.start").tap()
        XCTAssertEqual(require("session.anchor").label, initialAnchor)
        XCTAssertEqual(require("session.support").label, initialSupport)
    }

    func testCAnchorAndSupportRemainUnchangedAfterRealSeventyFiveSeconds() {
        launch()
        openPracticeFromLibrary()
        assertHandCue()
        assertNoPracticeTaskSemantics()
        for identifier in ["session.close", "session.favorite", "session.more", "session.guidance", "session.end"] {
            assertAccessibleControl(identifier)
        }
        capture("05-practice-at-entry")
        attachText(app.debugDescription, name: "practice-entry-accessibility-tree")
        let started = ProcessInfo.processInfo.systemUptime
        for _ in 0..<3 {
            Thread.sleep(forTimeInterval: 25)
            assertHandCue()
            assertNoPracticeTaskSemantics()
            XCTAssertTrue(require("session.close").isHittable)
            XCTAssertTrue(require("session.end").isHittable)
        }
        XCTAssertGreaterThanOrEqual(ProcessInfo.processInfo.systemUptime - started, 75)
        attachText("Actual monotonic elapsed seconds: \(ProcessInfo.processInfo.systemUptime - started)", name: "real-dwell-duration")
        capture("06-practice-after-real-75-seconds")
        attachText(app.debugDescription, name: "practice-after-75s-accessibility-tree")
        require("session.end").tap()
        assertExitedImmediately()
    }

    func testDOptionalUnnumberedGuidanceReturnsToSameCue() {
        launch(); openPracticeFromLibrary()
        require("session.guidance").tap()
        require("session.guidance.content")
        let labels = app.staticTexts.allElementsBoundByIndex.map(\.label)
        XCTAssertTrue(labels.contains("把一只手放在桌面或腿上，找到一个接触点。"))
        XCTAssertTrue(labels.contains("留意那里是温、凉、软，还是有一点压力。感觉模糊也可以。"))
        for label in labels {
            XCTAssertNil(label.range(of: #"^\s*([0-9一二三四]+[、.．]|第[0-9一二三四]+步)"#, options: .regularExpression), "Guidance must be prose, not numbered tasks: \(label)")
        }
        assertNoPracticeTaskSemantics()
        capture("07-optional-guidance-unnumbered")
        let back = requireReachable("session.guidance.return")
        back.tap()
        assertHandCue()
        capture("08-guidance-return-same-cue")
    }

    func testETextAndMotionActionsAreAccessibleAndPerVisit() {
        launch(); openPracticeFromLibrary()
        require("session.more").tap()
        let hide = require("session.toggleText")
        XCTAssertEqual(hide.label, "收起文字"); XCTAssertTrue(hide.isHittable); hide.tap()
        XCTAssertFalse(element("session.anchor").exists)
        XCTAssertFalse(element("session.support").exists)
        XCTAssertTrue(require("session.showText").isHittable)
        capture("09-practice-text-hidden")
        require("session.showText").tap(); assertHandCue()
        require("session.more").tap()
        let freeze = require("session.toggleMotion")
        XCTAssertEqual(freeze.label, "让画面停一会儿"); XCTAssertTrue(freeze.isHittable); freeze.tap()
        require("session.more").tap()
        XCTAssertEqual(require("session.toggleMotion").label, "让画面继续")
        require("session.toggleMotion").tap()
        assertHandCue()
        require("session.close").tap(); assertExitedImmediately()
        require("practice.hands-contact").tap()
        assertHandCue()
        require("session.more").tap()
        XCTAssertEqual(require("session.toggleMotion").label, "让画面停一会儿", "Per-visit freeze must reset for a genuinely new visit.")
        require("session.toggleText").tap()
        require("session.close").tap(); assertExitedImmediately()
    }

    func testFOneOpenedVisitAcrossSheetsBackgroundAndImmediateClose() {
        launch(); openPracticeFromLibrary()
        require("session.guidance").tap(); require("session.guidance.content")
        require("session.detail.close").tap(); assertHandCue()
        require("session.more").tap(); require("session.sourcesButton").tap()
        require("session.sources"); capture("10-practice-local-sources")
        require("session.detail.close").tap(); assertHandCue()
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 5) || app.state == .runningBackgroundSuspended)
        Thread.sleep(forTimeInterval: 3)
        app.activate()
        assertHandCue(); assertNoPracticeTaskSemantics()
        XCTAssertFalse(app.buttons["继续练习"].exists)
        XCTAssertFalse(app.buttons["恢复练习"].exists)
        capture("11-background-return-no-resume")
        require("session.close").tap(); assertExitedImmediately()
        openHistory()
        XCTAssertEqual(historyRows.count, 1, "Sheets, foreground return and close must not duplicate one presented visit.")
        let row = historyRows.element(boundBy: 0)
        XCTAssertTrue(row.label.contains("手心的接触"))
        XCTAssertNotNil(row.label.range(of: #"\d"#, options: .regularExpression), "History should include the opened date.")
        for forbidden in ["秒", "完成", "得分", "完整停留", "停留片刻", "累计"] {
            XCTAssertFalse(row.label.contains(forbidden), "History must contain title/date without measurement: \(row.label)")
        }
        capture("12-one-opened-history-title-date")
        require("sheet.done").tap()
        tab("练习"); require("practice.hands-contact").tap(); require("session.end").tap(); assertExitedImmediately()
        openHistory()
        XCTAssertEqual(historyRows.count, 2, "A genuinely new presentation should add exactly one new opened record.")
    }

    func testGFavoritesAppearanceMotionAndHapticsPersistAndHistoryClearsSeparately() {
        launch(); openPracticeFromLibrary()
        require("session.favorite").tap()
        XCTAssertEqual(require("session.favorite").value as? String, "已收藏")
        require("session.close").tap(); tab("设置")
        let motion = require("settings.motion")
        XCTAssertEqual(motion.value as? String, "1")
        tapNativeSwitch(motion)
        XCTAssertEqual(motion.value as? String, "0")
        let haptics = require("settings.haptics")
        XCTAssertEqual(haptics.value as? String, "0")
        tapNativeSwitch(haptics)
        XCTAssertEqual(haptics.value as? String, "1")
        require("settings.appearance").tap(); app.buttons["深色"].tap()
        capture("13-dark-global-motion-off")
        tab("此刻"); require("home.start"); capture("13b-home-dark-cta")
        app.terminate(); launch(reset: false)
        tab("设置")
        XCTAssertEqual(require("settings.motion").value as? String, "0")
        XCTAssertEqual(require("settings.haptics").value as? String, "1")
        let appearance = require("settings.appearance")
        XCTAssertTrue((appearance.label + " " + (appearance.value as? String ?? "")).contains("深色"))
        let clear = requireReachable("settings.clearHistory"); clear.tap()
        app.buttons["清空记录"].tap()
        openHistory()
        XCTAssertEqual(historyRows.count, 0)
        require("sheet.done").tap()
        tab("练习"); require("library.favorites").tap()
        require("practice.hands-contact").tap()
        XCTAssertEqual(require("session.favorite").value as? String, "已收藏")
        capture("14-favorite-restored-after-clear")
    }

    func testHColdPracticeURLAndTrueWarmRoutesCoordinateOpenSheets() {
        launch(skipOnboarding: false)
        require("onboarding.skip")
        app.terminate()
        configureLaunch(reset: false, skipOnboarding: false)
        app.open(URL(string: "cikemindfulness://practice/hands-contact")!)
        assertHandCue()
        XCTAssertFalse(element("onboarding.skip").exists)
        capture("15-cold-url-route")
        require("session.close").tap(); assertExitedImmediately()
        tab("设置"); let privacy = requireReachable("settings.privacy"); privacy.tap()
        require("guide.privacy")
        openTrueWarmURL("cikemindfulness://practice/hands-contact")
        assertHandCue()
        XCTAssertFalse(element("guide.privacy").exists)
        require("session.guidance").tap(); require("session.guidance.content")
        openTrueWarmURL("cikemindfulness://widget-guide")
        require("guide.widget")
        XCTAssertFalse(element("session.close").exists)
        capture("16-true-warm-route-from-nested-sheet")
        require("sheet.done").tap()
        openHistory()
        XCTAssertEqual(historyRows.count, 2, "Cold and warm practice presentations are two visits; routing away adds none.")
    }

    func testIWarmRouteDuringFirstOnboardingPersistsItsDismissal() {
        launch(skipOnboarding: false)
        require("onboarding.skip")
        openTrueWarmURL("cikemindfulness://practice/hands-contact")
        assertHandCue()
        XCTAssertFalse(element("onboarding.skip").exists)
        require("session.close").tap(); assertExitedImmediately()
        app.terminate(); launch(reset: false, skipOnboarding: false)
        require("home.anchor")
        XCTAssertFalse(element("onboarding.skip").exists)
    }

    func testJMaximumAccessibilityTypeKeepsInstructionAndExitReadableAndReachable() {
        launch(extraArguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        let anchor = require("home.anchor")
        XCTAssertFalse(anchor.label.isEmpty); XCTAssertTrue(anchor.isHittable)
        capture("17a-home-instruction-max-accessibility-type")
        let support = require("home.support"); reveal(support)
        XCTAssertTrue(support.isHittable)
        let start = require("home.start"); reveal(start); XCTAssertTrue(start.isHittable)
        capture("17-home-max-accessibility-type")
        start.tap()
        let sessionAnchor = require("session.anchor")
        XCTAssertTrue(sessionAnchor.isHittable)
        let sessionSupport = require("session.support"); reveal(sessionSupport)
        XCTAssertTrue(sessionSupport.isHittable)
        XCTAssertTrue(require("session.close").isHittable)
        XCTAssertTrue(require("session.end").isHittable)
        for identifier in ["session.close", "session.guidance", "session.end"] { assertAccessibleControl(identifier) }
        capture("18-practice-max-accessibility-type")
        require("session.guidance").tap()
        let back = requireReachable("session.guidance.return")
        XCTAssertTrue(back.isHittable)
        capture("19-guidance-max-accessibility-type")
        back.tap(); require("session.end").tap(); assertExitedImmediately()
    }

    func testKLocalLibraryEvidencePrivacyAndUnifiedLockscreenHelp() {
        launch(); tab("练习")
        require("library.family").tap(); require("library.family.hands").tap()
        XCTAssertFalse(element("practice.feet-ground").exists)
        require("practice.hands-contact").tap(); assertHandCue()
        require("session.more").tap(); require("session.sourcesButton").tap(); require("session.sources")
        require("session.detail.close").tap(); require("session.close").tap()
        tab("设置"); let evidence = requireReachable("settings.evidence"); evidence.tap()
        require("guide.evidence"); capture("20-bundled-evidence")
        require("sheet.done").tap()
        let privacy = requireReachable("settings.privacy"); privacy.tap()
        require("privacy.local"); capture("21-local-privacy")
        require("sheet.done").tap(); tab("此刻")
        require("home.companion").tap()
        require("companion.widgetGuide").tap(); require("guide.widget")
        capture("22-unified-widget-instructions")
        XCTAssertEqual(app.alerts.count, 0)
    }

    func testFamilyWithoutFavoritesCanReturnToSavedPractices() {
        launch()
        tab("练习")
        require("library.favorites").tap()
        let browse = app.buttons["看看全部练习"]
        XCTAssertTrue(browse.waitForExistence(timeout: 5))
        browse.tap()

        require("practice.hands-contact").tap()
        require("session.favorite").tap()
        require("session.close").tap()
        require("library.favorites").tap()
        require("library.family").tap()
        require("library.family.feet").tap()

        let showSaved = app.buttons["查看全部收藏"]
        XCTAssertTrue(showSaved.waitForExistence(timeout: 5))
        showSaved.tap()
        XCTAssertTrue(require("practice.hands-contact").isHittable)
        XCTAssertFalse(element("practice.hands-weight").exists)
    }

    func testWidgetFallbackPracticeCanBeFoundInFavoritesAndHistory() {
        launch()
        openTrueWarmURL("cikemindfulness://practice/sight-here")
        XCTAssertTrue(app.navigationBars["看看此刻"].waitForExistence(timeout: 5))
        require("session.favorite").tap()
        require("session.close").tap()
        tab("练习")
        require("library.favorites").tap()
        require("practice.sight-here").tap()
        XCTAssertEqual(require("session.favorite").value as? String, "已收藏")
        require("session.favorite").tap()
        require("session.close").tap()
        XCTAssertFalse(element("practice.sight-here").exists)

        openHistory()
        XCTAssertEqual(historyRows.count, 2)
        let row = historyRows.element(boundBy: 0)
        XCTAssertTrue(row.label.contains("看看此刻"), row.label)
        row.tap()
        XCTAssertTrue(app.navigationBars["看看此刻"].waitForExistence(timeout: 5))
        XCTAssertEqual(require("session.favorite").value as? String, "未收藏")
    }

    private var historyRows: XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "history.open."))
    }

    private func assertHandCue(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(require("session.anchor").label, handAnchor, file: file, line: line)
        XCTAssertEqual(require("session.support").label, handSupport, file: file, line: line)
        XCTAssertTrue(app.navigationBars["手心的接触"].exists, file: file, line: line)
    }

    private func assertNoPracticeTaskSemantics(file: StaticString = #filePath, line: UInt = #line) {
        for obsolete in ["session.progress", "session.pause", "session.completed", "session.done", "session.step"] {
            XCTAssertFalse(element(obsolete).exists, "Obsolete timed accessibility element: \(obsolete)", file: file, line: line)
        }
        XCTAssertEqual(app.progressIndicators.count, 0, file: file, line: line)
        // One native AX snapshot includes every label/value/identifier, including
        // hidden ancestors. This preserves tree-wide coverage without hundreds
        // of repeated IPC queries that can add a minute to each dwell checkpoint.
        let tree = app.debugDescription
        for forbidden in ["倒计时", "剩余", "完成", "得分", "进度", "第 1 步", "第一步", "继续练习", "恢复练习"] {
            XCTAssertFalse(tree.contains(forbidden), "Timed/task semantics leaked into accessibility: \(forbidden)", file: file, line: line)
        }
        XCTAssertNil(tree.range(of: #"[0-9]+\s*(秒|分钟)|[0-9]+\s*/\s*[0-9]+"#, options: .regularExpression), "Numeric duration/step leaked into accessibility.", file: file, line: line)
    }

    private func assertAccessibleControl(_ identifier: String, file: StaticString = #filePath, line: UInt = #line) {
        let control = require(identifier, file: file, line: line)
        XCTAssertTrue(control.isHittable, file: file, line: line)
        XCTAssertFalse(control.label.isEmpty, "Accessible action must have a name: \(identifier)", file: file, line: line)
        // UIKit toolbar AX bounds can be smaller than its expanded hit region.
        // Preserve native geometry without treating those bounds as hit-area proof.
        attachText("\(identifier): \(control.frame)", name: "native-control-bounds-\(identifier)")
    }

    private func assertExitedImmediately(file: StaticString = #filePath, line: UInt = #line) {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element("session.close"))
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: 2), .completed, "One action must exit directly without a closing/summary page.", file: file, line: line)
        XCTAssertTrue(app.tabBars.firstMatch.isHittable, file: file, line: line)
        for obsolete in ["session.completed", "session.done", "session.summary"] {
            XCTAssertFalse(element(obsolete).exists, file: file, line: line)
        }
    }

    private func openPracticeFromLibrary() {
        tab("练习"); require("practice.hands-contact").tap(); require("session.close")
    }

    private func openHistory() {
        tab("设置")
        let history = requireReachable("settings.history"); history.tap()
        require("history.content")
    }

    private func configureLaunch(reset: Bool, skipOnboarding: Bool, extraArguments: [String] = []) {
        app.launchArguments = ["--ui-testing", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        if reset { app.launchArguments.append("--reset-state") }
        if skipOnboarding { app.launchArguments.append("--skip-onboarding") }
        app.launchArguments += extraArguments
    }

    private func launch(reset: Bool = true, skipOnboarding: Bool = true, extraArguments: [String] = []) {
        configureLaunch(reset: reset, skipOnboarding: skipOnboarding, extraArguments: extraArguments)
        app.launch()
    }

    private func openTrueWarmURL(_ string: String) {
        // This API delivers through SpringBoard to the existing process.
        // XCUIApplication.open can relaunch, so it is reserved for the cold test.
        XCUIDevice.shared.system.open(URL(string: string)!)
        let openLabel = NSPredicate(format: "label IN %@", ["打开", "Open"])
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let systemOpen = springboard.alerts.buttons.matching(openLabel).firstMatch
        if systemOpen.waitForExistence(timeout: 3) { systemOpen.tap() }
        else {
            let appOpen = app.alerts.buttons.matching(openLabel).firstMatch
            if appOpen.exists { appOpen.tap() }
        }
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 8))
    }

    private func tapNativeSwitch(_ toggle: XCUIElement) {
        // SwiftUI's AX frame includes the whole row. Its trailing switch is the target.
        XCTAssertTrue(toggle.isHittable)
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
    }

    private func tab(_ title: String) {
        let button = app.tabBars.buttons[title]
        XCTAssertTrue(button.waitForExistence(timeout: 5)); button.tap()
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    @discardableResult
    private func require(_ identifier: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let result = element(identifier)
        XCTAssertTrue(result.waitForExistence(timeout: 8), "Missing native element: \(identifier)", file: file, line: line)
        return result
    }

    @discardableResult
    private func requireReachable(_ identifier: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        // Native Form/List rows can be absent from AX until scrolled onscreen.
        let target = element(identifier)
        reveal(target)
        return require(identifier, file: file, line: line)
    }

    private func reveal(_ target: XCUIElement) {
        if target.isHittable { return }
        for _ in 0..<10 {
            app.swipeUp()
            if target.isHittable { return }
        }
        for _ in 0..<10 {
            app.swipeDown()
            if target.isHittable { return }
        }
        XCTAssertTrue(target.isHittable, "Element must be reachable by scrolling: \(target.identifier)")
    }

    private func capture(_ name: String) {
        XCTContext.runActivity(named: name) { activity in
            let attachment = XCTAttachment(screenshot: app.screenshot())
            attachment.name = name; attachment.lifetime = .keepAlways; activity.add(attachment)
        }
    }

    private func attachText(_ text: String, name: String) {
        let attachment = XCTAttachment(string: text)
        attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
    }
}
