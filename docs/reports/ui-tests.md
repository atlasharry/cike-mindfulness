# Native UI test report

Status: the frozen native petals/flowing-light drawing and dynamic AccentColor tint build passed a fresh complete run of **13 native UI tests, 0 failed, 0 skipped** at 21:11:55 on 2026-11-06. `xcodebuild` exited 0. No fixtures or selectors changed for this revalidation; the UI source hashes matched from start to finish.

## Scope

`Tests/UITests/NowMindfulUITests.swift` exercises the native `com.local.cikemindfulness` app through XCTest, with the `--ui-testing` isolated defaults suite. Each test resets that suite, while explicit relaunches preserve it. No real user defaults, device signing, physical phone, network service, accelerated clock, or production route injection is used.

Thirteen end-to-end tests cover:

- Finishing onboarding without optional setup, then retaining completion after process restart.
- Filtering the library by hands, adding/removing a favorite, and restoring it after process restart.
- A cold launch through the registered `cikemindfulness://practice/hands-contact` URL using the public `XCUIApplication.open(_:)` API, including the practice-specific evidence sheet.
- Three genuine warm URL events using public `XCUIDevice.shared.system.open(_:)`: during onboarding, over an open settings sheet, and interrupting an active practice with its sources sheet open. The interrupted practice must retain an incomplete history record.
- The fallback practice URL resolving even when the complete bundled catalog loads.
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

## Native simulator results

- `bash -n scripts/test-simulator.sh`: passed.
- `scripts/test-simulator.sh --help`: passed.
- Standalone iOS 17 arm64 simulator Swift typecheck, with the installed XCTest overlay/framework paths: passed.
- Device: isolated iPhone 16 Pro simulator `17BB6E55-DB12-4182-BD8C-BD1E43A3AE08`, iOS 27.2 build `24B8117`. Initial boot/data migration completed normally in 2 minutes 18 seconds.
- First full run: `artifacts/uitests/20261106-195232-63924/TestResults.xcresult`, **10 passed / 3 failed / 0 skipped**, 336.456 test seconds. Exported native captures, recordings, event archives, and failure hierarchies are in its `attachments/` directory. `summary.json` records the actual result. Its exact test source is preserved as `first-run-test-source.swift`.
- Targeted correction run: `artifacts/uitests/20261106-200114-67104/TestResults.xcresult`, **5 passed / 0 failed / 0 skipped**, 110.036 test seconds. Exported captures include dark appearance and persisted preferences. This does not by itself replace a complete suite result.
- Pre-polish full run: `artifacts/uitests/20261106-200330-67407/TestResults.xcresult`, **13 passed / 0 failed / 0 skipped**, 329.327 test seconds. Its summary, source snapshot, native attachments and 19 PNGs remain available as earlier evidence.
- Earlier full run after layout/contrast visual fixes: `artifacts/uitests/20261106-202228-73525/TestResults.xcresult`, **13 passed / 0 failed / 0 skipped**, 316.228 test seconds. Its summary, source hashes and native captures remain historical evidence for that UI batch.
- Latest full run for frozen petals/flowing light and dynamic AccentColor: `artifacts/uitests/20261106-210629-83787/TestResults.xcresult`, **13 passed / 0 failed / 0 skipped**, 316.568 test seconds. `summary.json` independently records `result: Passed`, the 13-case denominator, device model, OS version, and build. The test source is preserved as `test-source.swift`; `ui-source-sha256-start.txt` and `ui-source-sha256.txt` match exactly.
- Latest native attachments: `artifacts/uitests/20261106-210629-83787/attachments/manifest.json`. For convenient review, 19 unmodified native PNGs have readable filenames in `artifacts/uitests/20261106-210629-83787/screenshots/`, covering onboarding, home, library, practice, completion/history, evidence/privacy, companion affordance, widget guide, accessibility text size, and dark preferences. These captures supersede earlier screenshots for the current UI.

The latest tested drawing source is `App/UI/ContourField.swift` SHA-256 `cc28794dbae60a6b77c876a6b4cd09de77ca4302754430f17ed875d60a17928a`; the tested root/tint source is `App/UI/RootView.swift` SHA-256 `71a5bfc106f8056aaaf4b8d44018a67598b1ec4cddf5add8df82e698366c9e91`. The complete UI manifest is retained with the result. The existing pause/background and interaction tests passed with the new Canvas drawing; this suite does not measure sustained frame rate or compare animation phase pixel by pixel.

The three first-run failures were diagnosed from native evidence before corrections:

1. SwiftUI exposes the haptic toggle as a combined label/control row. Its synthesized default tap was at logical `(201, 286.8)`, while the actual native switch was at the trailing edge. The failure screenshot still showed the switch off after 31 seconds. Targeting the actual trailing switch region made change-and-relaunch persistence pass; no production change was needed.
2. `XCUIApplication.open(_:)` launches the application anew; it is appropriate for the cold-launch test. The fallback test incorrectly assumed its former tab would survive that launch. It now explicitly selects the library before rechecking the healthy catalog.
3. The interruption test used that same launching API, resetting the UI-test suite under its launch flags instead of delivering a warm event. The three warm scenarios now use documented `XCUISystem.open(_:)`, with public Open/打开 alert handling if the system presents consent. The corrected log records `Opening default application for URL` and the partial-history assertion passes.

No production code was changed for these corrections. Companion lifecycle/system-host presentation and physical-device behavior are separate from these app UI results.

Testing stops after this complete passing run unless an actual UI code change or a new unresolved concern requires another check.

## Separate system-surface suite

`Tests/SystemSurfaceTests/SystemSurfaceTests.swift` is independent from the ordinary app UI tests. Its execution and system-surface findings are tracked by the integration owner on a separate simulator.

- `testActualLiveActivityLifecycleAndSystemSurfaceCaptures` starts an actual ActivityKit companion through the native app, requires the active state, captures Home and an island long-press, reveals Notification Center as the simulator lock-screen host, then requires successful ending. Full-screen native screenshots, SpringBoard accessibility trees, and observations are retained as XCTest attachments. The lifecycle result is kept distinct from whether each system surface was identified by accessible text.
- `testExploreActualAccessoryWidgetPlacementThroughSystemUI` attempts the genuine Notification Center → wallpaper customization → accessory picker flow using English/Chinese selectors. It targets the installed `MindfulInvitation` widget (display name `此刻的邀请`). If a system entry is unavailable or final placement cannot be identified, it skips with captured evidence rather than reporting placement success.

Both use only public XCTest app/device/coordinate APIs; neither uses private device events, simulator preference injection, wallpaper database edits, or a preview substituted for an actual system surface. Teardown attempts to end a remaining companion. Source typechecking passed. This report does not infer their runtime result from the ordinary app suite.

Once configured, run lifecycle first with `-only-testing:SystemSurfaceTests/SystemSurfaceTests/testActualLiveActivityLifecycleAndSystemSurfaceCaptures`; run widget exploration separately with `-only-testing:SystemSurfaceTests/SystemSurfaceTests/testExploreActualAccessoryWidgetPlacementThroughSystemUI`. Use a separate result bundle for each so screenshots and any skips remain attributable.
