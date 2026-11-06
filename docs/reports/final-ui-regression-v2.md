# Final ordinary v2 UI regression — build 1.0.0 (2)

**PASS: 11/11 native UI tests, 0 failures, 0 skips, 519.015 seconds.** Fresh app/widget/Metal/asset/test compilation succeeded and `xcodebuild test` exited 0. The unchanged `NowMindfulUITests.swift` suite was the only executed test target. No production, project or test source was edited for this run.

Run: 2026-11-07 03:09–03:18 Asia/Shanghai, preview iPhone 16 Pro `0165D584-9827-4E54-BF93-2B3C434C3EA8`, iOS 27.2 runtime `24B8117`, isolated `build/FinalUIRegressionDerivedData`, Debug configuration. Built App and extension both report **1.0.0 / build 2**, iOS 17 minimum, simulator 27.2 SDK. This is functional UI regression evidence; it does not stand in for the separate Release performance run.

Before testing, actual device settings reported **Light / standard Large / Reduce Motion OFF**; the accessibility defaults also read `0` and `simctl ui content_size` read `large`. After completion the device was explicitly restored and rechecked as Light / Large / Reduce Motion OFF, then released. QA17BB, SE and the dedicated eight-hour soak simulator were not accessed.

## Scope and observations

All eleven existing untimed cases passed without harness changes: optional onboarding and persistent dismissal; stable family choices without fake history; unchanging anchor/support beyond the real dwell threshold; optional unnumbered guidance; accessible text/motion controls; immediate exits; one opened visit across sheets/background; title/date history; favorite/settings persistence and independent history clearing; cold plus true warm routes including nested sheets/onboarding; maximum accessibility type; bundled library/evidence/privacy/unified lockscreen help.

The dwell case completed three actual 25-second waits with **92.75851725001121 monotonic seconds** including assertions. Anchor/support remained identical at every checkpoint, no countdown/progress/step/duration/completion/resume accessibility semantics appeared, and no automatic ending occurred. Footer exit then returned directly to the tab UI.

I inspected the current maximum-type practice capture: the complete cue/support and opaque fixed footer actions remain readable and separated. The hidden-text capture keeps a visible `显示文字` action and both exits; the normal Home invitation/start/lockscreen entry is unobstructed. These are native simulator images, not component renderings.

## Artifacts

`artifacts/final-ui-regression-v2/20261107-030922/` contains:

- `TestResults.xcresult`, complete `test.log`, structured `summary.json`, and exact `command.json`.
- Full exported `attachments/`, **24 named native screenshots** in `screenshots/`, entry/final practice AX trees, and `real-dwell-duration.txt`.
- `built-version-metadata.json` and `binary-sha256.json` for the actual executable, debug dylib, Metal library, asset catalog, App/extension Info and widget executable.
- Before/after device settings, restore action and preflight state log.
- `frozen-runtime-manifest.json`, `source-before.json`, `source-after.json` and `checkpoint-verification.json`.

The latest bounded footer/menu changes are included through `PracticeView.swift` hash `e0385b1744bbcdb93695f4aded8f5476c552840bae33db168951e98a68c7c142`. These tests exercise normal available-motion menu actions. The disabled Reduce Motion/global-motion menu captions are outside this eleven-case run’s coverage.

## Frozen-source and checkpoint audit

Every one of the **43 inputs** in `artifacts/performance-v2/final-runtime-source.json` matched before and after the run, including App/Shared/Widgets, Config, project/schemes and the isolated performance test/wrapper. The manifest file itself remained byte-identical. The owned UI test source also remained unchanged. The original manifest records earlier Git head `271e7af`; root created checkpoint `a5cf45b829f213d44ec40d6b0352408ae6c69237` during the test without changing these file contents. All 43 checkpoint blobs and the UI test blob were independently SHA-256 checked against the frozen/current files, with **zero mismatches**.

Frozen manifest SHA-256: `9b468ef5e021d12bfbb53f7ae700375d1f63efb8bf3b85297148ae344c3cbe53`.

| Key input | SHA-256 |
| --- | --- |
| `App/UI/PracticeView.swift` | `e0385b1744bbcdb93695f4aded8f5476c552840bae33db168951e98a68c7c142` |
| `App/UI/RootView.swift` | `4964ef38fcdbb849757d5e65a9c80fd3cfdafe3ac4bd9520fddd09949e7fc2b0` |
| `App/UI/PresenceField.swift` | `658604c2f1d9df35ee009627cd9f17666cea375612fe34307f5b230a06d366b2` |
| `App/Shaders/PresenceLight.metal` | `66c88f30abd60316df97fc132f8a011342e10d405381378efa78066de0c6b04f` |
| `Widgets/NowMindfulWidgets.swift` | `f764d2ec22fc8e426cb7d65edb378940c79083cd3da04863de1183a28a8f9f3a` |
| `NowMindful.xcodeproj/project.pbxproj` | `686e8f66ec816cb2e4e39a2d8939b276f068fd1852b09aa3d9d6ca98aa3b5c85` |
| `Tests/UITests/NowMindfulUITests.swift` | `3273cebe9bd9d1248a632f8557d22eb1a796bee131a1eb5d38572d5cbe13a3e0` |

## Case results

| Native case | Passed seconds |
| --- | ---: |
| `testAOnboardingNeedsNoOptionalSetupAndPersists` | 14.292 |
| `testBInvitationFamilyChoiceStableAndDoesNotCreateHistory` | 28.276 |
| `testCAnchorAndSupportRemainUnchangedAfterRealSeventyFiveSeconds` | 117.863 |
| `testDOptionalUnnumberedGuidanceReturnsToSameCue` | 21.158 |
| `testETextAndMotionActionsAreAccessibleAndPerVisit` | 52.581 |
| `testFOneOpenedVisitAcrossSheetsBackgroundAndImmediateClose` | 66.611 |
| `testGFavoritesAppearanceMotionAndHapticsPersistAndHistoryClearsSeparately` | 71.859 |
| `testHColdPracticeURLAndTrueWarmRoutesCoordinateOpenSheets` | 45.859 |
| `testIWarmRouteDuringFirstOnboardingPersistsItsDismissal` | 19.973 |
| `testJMaximumAccessibilityTypeKeepsInstructionAndExitReadableAndReachable` | 30.287 |
| `testKLocalLibraryEvidencePrivacyAndUnifiedLockscreenHelp` | 50.256 |


System-surface, motion, performance and the larger eight-scenario accessibility matrix were not rerun here. The widget extension was freshly built with final metadata/source, but this suite does not independently recertify actual lockscreen widget placement or ActivityKit lifetime. Physical-device behavior, hardware haptics and hardware performance remain excluded. No ordinary notification permission, account, external-source navigation or new ActivityKit session was requested.
