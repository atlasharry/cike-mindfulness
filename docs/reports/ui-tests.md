# Native UI test report

Status: source implemented and typechecked; simulator execution is pending the runtime installation owned by the integration task. This file will be updated with actual test results when a simulator is available.

## Scope

`Tests/UITests/NowMindfulUITests.swift` exercises the native `com.local.cikemindfulness` app through XCTest, with the `--ui-testing` isolated defaults suite. Each test resets that suite, while explicit relaunches preserve it. No real user defaults, device signing, physical phone, network service, accelerated clock, or production route injection is used.

Nine end-to-end tests cover:

- Finishing onboarding without optional setup, then retaining completion after process restart.
- Filtering the library by hands, adding/removing a favorite, and restoring it after process restart.
- A cold launch through the registered `cikemindfulness://practice/hands-contact` URL using the public `XCUIApplication.open(_:)` API, including the practice-specific evidence sheet.
- Manual pause, real foreground/background transitions, explicit resume, and exclusion of paused/background elapsed time.
- The actual twenty-second `hands-move` practice completing and creating a completed history entry.
- Evidence, privacy, settings, widget-placement guide, and a companion action appropriate to the current native state.
- Core navigation and practice controls at accessibility text size.
- Appearance and haptic preferences surviving process restart.
- An early ending remaining an incomplete history entry, and clearing history without losing favorites.

Named XCTest screenshot attachments use `.keepAlways`, including failure screenshots. These are native app captures, not rendered web previews. The companion affordance test does not claim a real activity was started or that lock-screen/Dynamic Island presentation was validated; that requires the separate integration verification.

## Run

```bash
scripts/test-simulator.sh SIMULATOR_UDID
```

The script selects an existing iPhone if no UDID is supplied, boots it if needed, disables parallel test runners and signing, and writes `test.log` plus `TestResults.xcresult` under `artifacts/uitests/<timestamp>/`. It does not download runtimes or create devices.

For one case:

```bash
scripts/test-simulator.sh SIMULATOR_UDID -only-testing:NowMindfulUITests/NowMindfulUITests/testColdLaunchPracticeURLReachesRequestedPractice
```

Export native screenshot attachments after a run:

```bash
xcrun xcresulttool export attachments --path artifacts/uitests/RUN/TestResults.xcresult --output-path artifacts/uitests/RUN/attachments
```

## Verification so far

- `bash -n scripts/test-simulator.sh`: passed.
- `scripts/test-simulator.sh --help`: passed.
- Standalone iOS 17 arm64 simulator Swift typecheck, with the installed XCTest overlay/framework paths: passed.
- `xcrun simctl list devices available`: no installed available devices at the initial check. This is not a simulator test pass.

Simulator results, screenshots, and any uncovered defects remain pending.

## Separate system-surface suite

`Tests/SystemSurfaceTests/SystemSurfaceTests.swift` is independent from the ordinary app UI tests. The integration owner will add its target and scheme.

- `testActualLiveActivityLifecycleAndSystemSurfaceCaptures` starts an actual ActivityKit companion through the native app, requires the active state, captures Home and an island long-press, reveals Notification Center as the simulator lock-screen host, then requires successful ending. Full-screen native screenshots, SpringBoard accessibility trees, and observations are retained as XCTest attachments. The lifecycle result is kept distinct from whether each system surface was identified by accessible text.
- `testExploreActualAccessoryWidgetPlacementThroughSystemUI` attempts the genuine Notification Center → wallpaper customization → accessory picker flow using English/Chinese selectors. It targets the installed `MindfulInvitation` widget (display name `此刻的邀请`). If a system entry is unavailable or final placement cannot be identified, it skips with captured evidence rather than reporting placement success.

Both use only public XCTest app/device/coordinate APIs; neither uses private device events, simulator preference injection, wallpaper database edits, or a preview substituted for an actual system surface. Teardown attempts to end a remaining companion. Source typechecking passed; neither scenario has yet run because the simulator runtime is still pending.

Once configured, run lifecycle first with `-only-testing:SystemSurfaceTests/SystemSurfaceTests/testActualLiveActivityLifecycleAndSystemSurfaceCaptures`; run widget exploration separately with `-only-testing:SystemSurfaceTests/SystemSurfaceTests/testExploreActualAccessoryWidgetPlacementThroughSystemUI`. Use a separate result bundle for each so screenshots and any skips remain attributable.
