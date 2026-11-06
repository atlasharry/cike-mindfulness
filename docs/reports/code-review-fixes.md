# Review fixes — 2026-11-06

Read all four findings in `code-review.md` before implementation and checked each against the owning code. Used systematic-debugging and receiving-code-review workflows to trace the presentation collision before changing it.

## Changes

- Added a Foundation-only `PresentationCoordinator` with explicit `pendingRoute`, requested/appeared/dismissing state, and completion-driven transitions. Root uses one full-screen cover for onboarding/practice; both it and the ordinary sheet forward `onAppear`/`onDismiss`. A route received during first onboarding waits for appearance, dismisses onboarding, then applies only after dismissal completes. Routes received over another sheet or practice follow the same barrier. Local companion-to-widget-guide navigation also queues its replacement.
- Dismissing a practice uses its existing `onDisappear` → `stop` path, which records nonzero elapsed time once as incomplete. The replacement route is applied after the cover dismisses. No arbitrary navigation delays were added.
- Added one foreground-only timer for the next civil 00/06/12/18 boundary, using the already tested calendar schedule. It refreshes `now`, reschedules itself, and is invalidated when inactive. Foreground return and system clock/timezone-change events refresh and reschedule it. Removed duplicate foreground refresh ownership from RootView. No notification scheduling or frame-based polling.
- Added `NSPrivacyAccessedAPICategorySystemBootTime` / `35F9.1` to the app privacy manifest for elapsed practice timing.
- Added `routablePractice(id:)`, which checks the healthy catalog then the known fallback catalog. Only its existing `sight-here` ID resolves through fallback; arbitrary unknown IDs still fail.
- Added six package regressions for appearance/dismissal coordination, latest-route handling, local sheet replacement, immediate routing, and healthy-catalog fallback resolution. Added four native UI regressions: warm route over privacy sheet; first onboarding route; healthy-catalog fallback route; interrupted practice with its evidence sheet visible and incomplete history retained.

## Verification

Test-first check: `swift test --filter PresentationCoordinatorTests` initially failed because the coordinator/resolver did not yet exist; after implementation all six cases passed.

Commands run from the repository root:

```sh
swift test
python3 -m unittest discover -s Tests/ContentTests -v
swiftc Tests/StateTests/PracticeClockChecks.swift App/State/PracticeClock.swift -o /tmp/mindful-session-tests && /tmp/mindful-session-tests
xcrun swiftc -typecheck -swift-version 5 -sdk /Applications/Xcode.app/Contents/Developer/Platforms/iPhoneSimulator.platform/Developer/SDKs/iPhoneSimulator27.2.sdk -target arm64-apple-ios17.0-simulator Shared/Core/*.swift Shared/Activity/*.swift App/Services/*.swift App/State/*.swift App/UI/*.swift App/NowMindfulApp.swift
xcrun swiftc -typecheck -swift-version 5 -sdk /Applications/Xcode.app/Contents/Developer/Platforms/iPhoneSimulator.platform/Developer/SDKs/iPhoneSimulator27.2.sdk -target arm64-apple-ios17.0-simulator -I /Applications/Xcode.app/Contents/Developer/Platforms/iPhoneSimulator.platform/Developer/usr/lib -F /Applications/Xcode.app/Contents/Developer/Platforms/iPhoneSimulator.platform/Developer/Library/Frameworks Tests/UITests/NowMindfulUITests.swift
plutil -lint App/PrivacyInfo.xcprivacy
git diff --check
```

Results: 29 package XCTest cases passed (existing 23 plus six new), 15 content tests passed, standalone active-time/pause/idempotent-resume/completion-clamp checks passed, full app and UI-test source typechecks passed against iOS 17 simulator target, manifest lint passed, diff whitespace check passed.

Integrated project build, actual simulator UI tests, timer boundary rendering, nested practice-sheet route dismissal, ActivityKit runtime and accessibility rendering remain pending root integration/runtime availability. The new Shared/Core source must be included by regenerating the XcodeGen project before integrated building. No integrated xcodebuild run or commit performed by this fix agent.
