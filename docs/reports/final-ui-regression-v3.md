# Final ordinary v2 regression — version 1.0.0 (3)

**PASS: 11/11 native UI tests, 0 failures, 0 skips, 514.313 seconds.** Fresh app/widget/Metal/assets/UI-test compilation succeeded; `xcodebuild test` exited 0. This is the last complete ordinary regression after the build-3 UI patch and supersedes the build-2 run for current runtime acceptance. The unchanged `NowMindfulUITests.swift` suite was the only executed test target; no runtime, project or test file was edited.

Run: 2026-11-07 04:55–05:04 Asia/Shanghai, QA iPhone 16 Pro `17BB6E55-DB12-4182-BD8C-BD1E43A3AE08`, iOS 27.2 runtime `24B8117`, isolated `build/FinalUIRegressionDerivedData`, Debug configuration. Actual built App and extension both report **1.0.0 / build 3**, iOS 17 minimum, simulator 27.2 SDK / Xcode `27B52`.

Before testing, actual OS settings reported **Light / standard Large / Reduce Motion OFF**; the accessibility defaults also read `0` and simulator content size read `large`. After completion the same state was explicitly restored and verified, and QA17BB was released. Preview0165, SE and the dedicated eight-hour soak simulator were not accessed. Physical-device validation is excluded.

## Ordinary behavior verified

The same eleven existing cases passed without source/harness edits: optional onboarding and persistent dismissal; stable manual family selection without history; stable anchor/support beyond the real dwell threshold; optional unnumbered guidance; accessible text/motion controls and per-visit reset; immediate top/footer exits; one opened visit across guidance/source sheets and background/foreground; title/date-only history; favorites/appearance/global-motion/haptics persistence and independent history deletion; cold and true warm routes including nested sheets/onboarding; maximum accessibility type; local library/evidence/privacy/unified widget-help flows.

The dwell case completed all three actual 25-second waits with **92.74033000000054 monotonic seconds** including intervening native assertions. Anchor/support remained identical, the native AX tree had no countdown/progress/step/duration/completion/resume semantics, and no automatic ending occurred. The footer then exited directly to the tab UI. Before/after AX snapshots and native screenshots are preserved.

The build-3 Home standard-XXL/XXXL reading scrim and deliberate hidden-text AX artwork change are present through the frozen source hashes. This run is the requested ordinary eleven-case regression, not another visual matrix or a substitute for the separate focused M check of those narrow cases.

## Evidence

Directory: `artifacts/final-ui-regression-v3/20261107-045523/`.

- `TestResults.xcresult`, full `test.log`, structured `summary.json` and exact `command.json`.
- Full exported native `attachments/`, **24 named native PNGs** in `screenshots/`, entry/final AX trees and `real-dwell-duration.txt`.
- `built-version-metadata.json` and `binary-sha256.json` for the actual executable, debug dylib, Metal library, assets, App/extension Info and widget executable.
- Preflight/restored OS settings and restore action.
- `frozen-runtime-manifest.json`, before/after audits and `checkpoint-verification.json`.

## Immutable build-3 provenance

Every one of the **43 runtime/build inputs** in `artifacts/package-rebuild/build3-runtime-source.json` matched before and after execution. The manifest file itself stayed byte-identical, and the owned UI-test file retained SHA-256 `3273cebe9bd9d1248a632f8557d22eb1a796bee131a1eb5d38572d5cbe13a3e0`.

All 43 checkpoint blobs at **`10f9a890dc6d20516fb55d545da4de5d49ad83c4`** and the UI-test blob were independently SHA-256 verified, with zero mismatches. Git HEAD remained that checkpoint through the audit. The manifest describes the Release package's source inputs; this functional UI run compiled Debug from those same immutable inputs and does not claim new Release/hardware performance measurements.

Frozen manifest SHA-256: `0516a679ae982331673fcfe2bb4581e47dafedfbd26393f8ac3d5aeb35cb254c`.

| Key source input | SHA-256 |
| --- | --- |
| `App/UI/RootView.swift` | `5f8eed08c708d9f5709e11d7ae102128f3d9720d7bfef8ef02089d369b105252` |
| `App/UI/PracticeView.swift` | `0f2ba1ac3a861d8fa1285bc66ec5c2311fdc7cd83d2cc6f1c3cd1b4f87bb3762` |
| `App/UI/PresenceField.swift` | `658604c2f1d9df35ee009627cd9f17666cea375612fe34307f5b230a06d366b2` |
| `App/Shaders/PresenceLight.metal` | `66c88f30abd60316df97fc132f8a011342e10d405381378efa78066de0c6b04f` |
| `Widgets/NowMindfulWidgets.swift` | `f764d2ec22fc8e426cb7d65edb378940c79083cd3da04863de1183a28a8f9f3a` |
| `NowMindful.xcodeproj/project.pbxproj` | `cf4bdbaa6a8e08f4dd5c334a3294fe8ca95919e670d31358f98fc60c85c751b3` |

## Native case results

| Case | Passed seconds |
| --- | ---: |
| `testAOnboardingNeedsNoOptionalSetupAndPersists` | 14.432 |
| `testBInvitationFamilyChoiceStableAndDoesNotCreateHistory` | 28.204 |
| `testCAnchorAndSupportRemainUnchangedAfterRealSeventyFiveSeconds` | 117.581 |
| `testDOptionalUnnumberedGuidanceReturnsToSameCue` | 20.829 |
| `testETextAndMotionActionsAreAccessibleAndPerVisit` | 52.075 |
| `testFOneOpenedVisitAcrossSheetsBackgroundAndImmediateClose` | 65.930 |
| `testGFavoritesAppearanceMotionAndHapticsPersistAndHistoryClearsSeparately` | 70.264 |
| `testHColdPracticeURLAndTrueWarmRoutesCoordinateOpenSheets` | 45.418 |
| `testIWarmRouteDuringFirstOnboardingPersistsItsDismissal` | 19.720 |
| `testJMaximumAccessibilityTypeKeepsInstructionAndExitReadableAndReachable` | 29.906 |
| `testKLocalLibraryEvidencePrivacyAndUnifiedLockscreenHelp` | 49.955 |


System-surface/motion/performance tests and the larger accessibility matrix were not rerun. Fresh extension compilation and correct metadata do not independently recertify lockscreen placement or ActivityKit lifetime; those have separate evidence. Hardware haptics, real-phone performance and disconnected offline execution are outside this run. No account, ordinary notification permission, external-source navigation or new ActivityKit session was requested.
