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
