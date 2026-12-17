import XCTest
import UIKit
import Darwin

/// Manual-only probes. The wrapper supplies explicit opt-in, mode, duration and deadline.
/// This target must not be added to the normal acceptance-test scheme.
@MainActor
final class PracticePerformanceTests: XCTestCase {
    private lazy var app = XCUIApplication(bundleIdentifier: "com.local.cikemindfulness")
    private var launchedApp = false
    private var mode = ""
    private var deadline = Date.distantPast
    private var expectedCue: [String] = []
    private var visitTitle = ""
    private var lastForegroundSampleUptime = -Double.infinity

    override func setUpWithError() throws {
        continueAfterFailure = false
        guard ProcessInfo.processInfo.environment["MINDFUL_PERF_OPT_IN"] == "1" else {
            throw XCTSkip("Manual performance probe is disabled. Use the explicit wrapper opt-in.")
        }
    }

    override func tearDownWithError() throws {
        // In particular, a skipped/unconfigured test must not terminate an existing app.
        guard launchedApp else { return }
        event("teardown")
        app.terminate()
        event("app-terminated")
        launchedApp = false
    }

    func testFiveMinuteActiveFrozenActiveProfile() throws {
        try configure(mode: "profile", duration: 300, warmup: 30)
        try enterOneBreathVisit()
        try movingArtworkPair(name: "profile-preflight")
        event("ready", ["warmup_seconds": 30])
        try waitRealSeconds(30)
        try phase("moving-1", seconds: 120)
        require("session.more").tap()
        let freeze = require("session.toggleMotion")
        XCTAssertEqual(freeze.label, "让画面停一会儿")
        freeze.tap()
        try waitRealSeconds(1)
        event("art-check-start", ["check": "profile-frozen-validation"])
        try artworkPair(name: "profile-frozen-validation", shouldMove: false)
        event("art-check-end", ["check": "profile-frozen-validation"])
        try phase("frozen", seconds: 60)
        require("session.more").tap()
        let resume = require("session.toggleMotion")
        XCTAssertEqual(resume.label, "让画面继续")
        resume.tap()
        try waitRealSeconds(1)
        try phase("moving-2", seconds: 120)
        event("measurement-complete")
        // Gives the host wrapper a chance to stop/finalize the attached trace.
        try waitRealSeconds(5)
        assertStableCue()
        try movingArtworkPair(name: "profile-postflight")
        try exitAndAssertOneVisit()
        event("probe-complete")
    }

    func testSixtyMinuteUntimedForegroundStay() throws {
        try configure(mode: "longstay", duration: 3600, warmup: 0)
        try enterOneBreathVisit()
        event("ready", ["duration_seconds": 3600])
        let origin = ProcessInfo.processInfo.systemUptime
        event("phase-start", ["phase": "longstay", "planned_seconds": 3600])
        var nextCueCheck = origin + 60
        for checkpoint in [0, 900, 1800, 2700, 3600] {
            let target = origin + Double(checkpoint)
            while ProcessInfo.processInfo.systemUptime < target {
                try checkDeadline()
                try sampleForeground()
                let now = ProcessInfo.processInfo.systemUptime
                if now >= nextCueCheck {
                    try sampleForeground(force: true)
                    event("cue-check-start")
                    assertStableCue()
                    event("cue-check-end")
                    try sampleForeground(force: true)
                    nextCueCheck += 60
                } else {
                    Thread.sleep(forTimeInterval: max(0.01, min(5, min(target, nextCueCheck) - now)))
                }
            }
            try checkDeadline()
            event("art-check-start", ["scheduled_elapsed_seconds": checkpoint])
            assertStableCue()
            try movingArtworkPair(name: "longstay-\(checkpoint / 60)m")
            event("art-check-end", ["scheduled_elapsed_seconds": checkpoint,
                                    "actual_elapsed_seconds": ProcessInfo.processInfo.systemUptime - origin])
            nextCueCheck = max(nextCueCheck, target + 60)
        }
        XCTAssertGreaterThanOrEqual(ProcessInfo.processInfo.systemUptime - origin, 3600)
        event("phase-end", ["phase": "longstay", "actual_seconds": ProcessInfo.processInfo.systemUptime - origin])
        event("measurement-complete", ["actual_elapsed_seconds": ProcessInfo.processInfo.systemUptime - origin])
        try exitAndAssertOneVisit()
        event("probe-complete")
    }

    private func configure(mode requested: String, duration: Int, warmup: Int) throws {
        let environment = ProcessInfo.processInfo.environment
        guard environment["MINDFUL_PERF_MODE"] == requested,
              Int(environment["MINDFUL_PERF_DURATION_SECONDS"] ?? "") == duration,
              let epoch = Double(environment["MINDFUL_PERF_DEADLINE_EPOCH"] ?? ""), epoch.isFinite else {
            throw XCTSkip("Explicit matching mode, duration and deadline are required; no app was launched.")
        }
        let supplied = Date(timeIntervalSince1970: epoch)
        guard Date().addingTimeInterval(Double(duration + warmup + 180)) < supplied else {
            throw XCTSkip("Insufficient time before this run's deadline; no app was launched.")
        }
        mode = requested
        deadline = supplied
        event("configured", ["duration_seconds": duration, "warmup_seconds": warmup,
                             "deadline_epoch": epoch])
    }

    private func enterOneBreathVisit() throws {
        try checkDeadline()
        app.launchArguments = ["--ui-testing", "--reset-state", "--skip-onboarding",
                               "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        launchedApp = true
        event("app-launched")
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        require("home.duration").tap()
        require("duration.0").tap()
        require("duration.apply").tap()
        require("home.choose").tap()
        let breath = element("home.family.breath")
        reveal(breath)
        breath.tap()
        let start = require("home.start")
        if !start.isHittable { app.swipeDown() }
        XCTAssertTrue(start.isHittable)
        start.tap()
        require("session.close")
        expectedCue = [require("session.anchor").label, require("session.support").label]
        let practiceNavigation = app.navigationBars.containing(.button, identifier: "session.close").firstMatch
        visitTitle = practiceNavigation.exists ? practiceNavigation.identifier : ""
        XCTAssertFalse(expectedCue.contains(where: { $0.isEmpty }))
        XCTAssertFalse(XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch.exists)
        assertStableCue()
        event("visit-entered", ["anchor": expectedCue[0], "support": expectedCue[1], "title": visitTitle])
    }

    private func phase(_ name: String, seconds: Int) throws {
        try checkDeadline()
        event("phase-start", ["phase": name, "planned_seconds": seconds])
        let start = ProcessInfo.processInfo.systemUptime
        try waitRealSeconds(Double(seconds))
        event("phase-end", ["phase": name, "actual_seconds": ProcessInfo.processInfo.systemUptime - start])
    }

    private func assertStableCue() {
        XCTAssertEqual(app.state, .runningForeground, "A nonforeground interval is invalid, not a motion failure.")
        XCTAssertEqual(require("session.anchor").label, expectedCue[0])
        XCTAssertEqual(require("session.support").label, expectedCue[1])
        XCTAssertTrue(require("session.close").isHittable)
        for old in ["session.progress", "session.pause", "session.completed", "session.done"] {
            XCTAssertFalse(element(old).exists)
        }
    }

    private func exitAndAssertOneVisit() throws {
        try checkDeadline()
        require("session.close").tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element("session.close"))
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: 2), .completed)
        XCTAssertTrue(app.tabBars.firstMatch.isHittable)
        let settings = app.tabBars.buttons["设置"]
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
        settings.tap()
        let history = element("settings.history")
        reveal(history)
        history.tap()
        require("history.content")
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "history.open."))
        XCTAssertEqual(rows.count, 1, "The entire foreground probe must remain one opened visit.")
        if !visitTitle.isEmpty { XCTAssertTrue(rows.element(boundBy: 0).label.contains(visitTitle)) }
        event("one-visit-verified", ["history_rows": rows.count])
        attachScreen("one-opened-visit-after-probe")
    }

    private func movingArtworkPair(name: String) throws {
        try artworkPair(name: name, shouldMove: true)
    }

    private func artworkPair(name: String, shouldMove: Bool) throws {
        try sampleForeground(force: true)
        // The accessible surface now follows the instrument square exactly.
        // The hint and the reflective background are both outside this region.
        let instrument = require("session.touch").frame
        let textTop = require("session.anchor").frame.minY
        let screen = XCUIScreen.main.screenshot()
        let image = try XCTUnwrap(screen.image.cgImage)
        let scale = CGFloat(image.width) / app.frame.width
        XCTAssertEqual(instrument.width, instrument.height, accuracy: 1)
        let side = min(instrument.width, instrument.height, textTop - instrument.minY)
        XCTAssertGreaterThan(side, 80, "Artwork ROI must exclude all text and footer controls.")
        let region = CGRect(x: (instrument.midX - side / 2) * scale, y: instrument.minY * scale,
                            width: side * scale, height: side * scale).integral
        attach(screen, name: name + "-a")
        let first = try packedPixels(image, region: region)
        try waitRealSeconds(2)
        let secondScreen = XCUIScreen.main.screenshot()
        attach(secondScreen, name: name + "-b")
        let second = try packedPixels(try XCTUnwrap(secondScreen.image.cgImage), region: region)
        XCTAssertEqual(first.count, second.count)
        let changed = zip(first, second).reduce(0) { $0 + ($1.0 == $1.1 ? 0 : 1) }
        try sampleForeground(force: true)
        event("art-pair", ["name": name, "expected": shouldMove ? "moving" : "frozen", "changed_channels": changed,
                           "roi": [Double(region.minX), Double(region.minY), Double(region.width), Double(region.height)]])
        if shouldMove {
            XCTAssertGreaterThan(changed, 1000, "If motion is absent, inspect scene/host inactivity before attributing a renderer fault.")
        } else {
            XCTAssertEqual(changed, 0, "The field must be pixel-identical before labeling the quiet phase frozen.")
        }
    }

    private func packedPixels(_ image: CGImage, region: CGRect) throws -> [UInt8] {
        let crop = try XCTUnwrap(image.cropping(to: region))
        let context = try XCTUnwrap(CGContext(data: nil, width: crop.width, height: crop.height,
            bitsPerComponent: 8, bytesPerRow: crop.width * 4, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(crop, in: CGRect(x: 0, y: 0, width: crop.width, height: crop.height))
        let bytes = try XCTUnwrap(context.data).assumingMemoryBound(to: UInt8.self)
        return Array(UnsafeBufferPointer(start: bytes, count: crop.width * crop.height * 4))
    }

    private func checkDeadline() throws {
        guard Date() < deadline.addingTimeInterval(-60) else {
            event("deadline-stop")
            throw NSError(domain: "PracticePerformanceProbe", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: "Stopping before the hard deadline to allow cleanup."])
        }
    }
    private func sampleForeground(force: Bool = false) throws {
        guard launchedApp else { return }
        let now = ProcessInfo.processInfo.systemUptime
        guard force || now - lastForegroundSampleUptime >= 5 else { return }
        // This is a lightweight public application-state query, not an AX-tree snapshot.
        // It cannot prove every SwiftUI scene transition between sampled observations.
        let state = app.state
        lastForegroundSampleUptime = ProcessInfo.processInfo.systemUptime
        let foreground = state == .runningForeground
        event("foreground-state", ["is_foreground": foreground, "state": String(describing: state)])
        guard foreground else {
            throw NSError(domain: "PracticePerformanceProbe", code: 2,
                          userInfo: [NSLocalizedDescriptionKey: "Observed nonforeground app state; measurement interval is invalid."])
        }
    }

    private func waitRealSeconds(_ seconds: TimeInterval) throws {
        try sampleForeground(force: true)
        let end = ProcessInfo.processInfo.systemUptime + seconds
        while ProcessInfo.processInfo.systemUptime < end {
            try checkDeadline()
            try sampleForeground()
            Thread.sleep(forTimeInterval: max(0.01, min(5, end - ProcessInfo.processInfo.systemUptime)))
        }
        try sampleForeground(force: true)
    }
    private func element(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }
    @discardableResult private func require(_ id: String) -> XCUIElement {
        let item = element(id)
        XCTAssertTrue(item.waitForExistence(timeout: 8), "Missing \(id)")
        return item
    }
    private func reveal(_ target: XCUIElement) {
        for _ in 0..<8 { if target.isHittable { return }; app.swipeUp() }
        for _ in 0..<8 { if target.isHittable { return }; app.swipeDown() }
        XCTAssertTrue(target.isHittable)
    }
    private func attachScreen(_ name: String) { attach(XCUIScreen.main.screenshot(), name: name) }
    private func attach(_ screenshot: XCUIScreenshot, name: String) {
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
    private func event(_ kind: String, _ extra: [String: Any] = [:]) {
        var payload: [String: Any] = ["kind": kind, "mode": mode,
            "epoch_seconds": Date().timeIntervalSince1970,
            "uptime_seconds": ProcessInfo.processInfo.systemUptime]
        extra.forEach { payload[$0.key] = $0.value }
        if let data = try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys]),
           let line = String(data: data, encoding: .utf8) {
            print("MINDFUL_PROBE_EVENT " + line)
            fflush(stdout)
        }
    }
}
