# Untimed v2 native acceptance

QA simulator reserved: `17BB6E55-DB12-4182-BD8C-BD1E43A3AE08` (iPhone 16 Pro, iOS 27.2). No review/small/long-soak simulator is used by this suite.

## Current status

The obsolete 13 timed-prototype tests have been replaced by 11 native v2 acceptance tests. Scoped `swiftc -typecheck` passed using the simulator SDK and XCTest Swift overlay, and `bash -n scripts/test-simulator.sh` passed. **Latest native run: 11 passed, 0 failed, 0 skipped**, in 518.206 seconds, on the freshly compiled repaired UI. Exact source hashes remained unchanged throughout the run. The earlier 5-pass/6-failure diagnostic run is retained below; its failed state is superseded by the verified rerun.

## Acceptance coverage

- Optional onboarding; persisted dismissal without setup or notification prompts.
- Invitation and support visible on home; first-screen lockscreen help; stable manual family selection without history.
- Real monotonic 75-second practice dwell with unchanged anchor/support, visible exits, and accessibility-tree checks against countdowns, progress, numeric durations/steps, completion and mandatory resume.
- Optional unnumbered prose guidance returning to the exact same anchor/support.
- Accessible hide/show text and freeze/continue artwork menu actions; per-visit state reset.
- Immediate top/footer exits; one opened visit across guidance/source sheets, background/foreground and closing; history shows title/date without duration/completion/score and a new presentation adds one record.
- Favorites and appearance/global-motion/haptics persistence; history deletion preserves favorites.
- Cold URL route and true warm system URL delivery from open root/nested sheets and first onboarding. `XCUIApplication.open` is restricted to cold launch; warm routes use `XCUIDevice.shared.system.open`.
- Maximum accessibility text size with scrollable instructions and reachable exits/guidance return.
- Bundled library, practice, sources, evidence, privacy and unified widget-help navigation without opening external source links or starting ActivityKit.

The 36 core/migration tests and renderer pixel/video acceptance remain separate evidence. UI toggle labels alone do not prove that pixels freeze. This suite does not duplicate all storage migration unit cases.

## Evidence and limits

`artifacts/untimed-v2-ui/preflight/source.json` records preflight source hashes. `network-source-scan.txt` records app/shared/widget network API and external-link matches. Native runs will record exact before/after SHA-256 source manifests alongside the xcresult and log, and keep named native screenshots in xcresult attachments.

Local flows contain no app network client; external links are explicit user actions. Simulator networking normally shares the host, so running the local flows without external navigation is not, by itself, a genuine network-disconnected test. No claim of fully isolated offline execution is made yet. Physical-device installation, VoiceOver spoken navigation, OLED/Always-On and hardware haptics/performance remain deferred to phone validation.

## First native run — 2026-11-06 23:36–23:43

Artifact directory: `artifacts/untimed-v2-ui/20261106-233612-26634/`. `TestResults.xcresult`, `test.log`, `summary.json`, full exported `attachments/` (native screenshots, AX trees and XCTest screen recordings), and 12 named `screenshots/` are preserved. `source-before.json` and `source-after.json` agree for every recorded source file: **no source changed during this run**.

Passed A/B/E/I/K: optional onboarding and persistent dismissal; invitation-first home and stable family selection with empty history; text and motion actions plus per-visit reset and direct top exit; true warm onboarding route; local library/sources/evidence/privacy/unified widget help. G reached and verified persistent dark appearance, motion off and haptics on before the harness failure below. H verified cold practice routing and true warm routing from the privacy sheet before being blocked by the guidance identifier.

Five failures (C/D/F/H/J) share one diagnosed production accessibility issue. The visible footer buttons inherit `session.title` from the enclosing GeometryReader instead of exposing `session.guidance` and `session.end`. The exported C failure AX tree (`attachments/87FCC1D3-EB6F-421B-8275-C071C4DABF53.txt`, lines 207–208) confirms both button labels and the inherited identifier. Their exposed AX frames are 74.7×18 and 108.3×34.3 points, so the claimed minimum target size needs a real native recheck after the UI repair. Anchor/support/top toolbar controls were found and stable. C reached the first 25-second explicit dwell checkpoint and then failed on the footer identifier; **the full real-75-second acceptance loop did not complete** despite 101.922 seconds of test wall time.

G failed because the harness required a lazily omitted offscreen Form row before scrolling to it. The harness now scrolls using the query, then asserts the same required identifier and reachability. This does not remove a product assertion. D/J guidance-return queries use the same scroll-before-require pattern. The all-descendant AX labels/values scan has been replaced by one full native `debugDescription` snapshot per checkpoint, retaining tree-wide forbidden-semantic checks while avoiding hundreds of redundant IPC reads. New entry/final AX attachments preserve the exact tested trees, and explicit named/hittable-control checks and native-frame attachments were added to top/footer controls. UIKit toolbar AX bounds are not treated as proof of its expanded hit region. The 75 seconds remain three real 25-second waits.

Native visual inspection also found dark ink on the filled cobalt PrimaryButton (home maximum-type capture), a low-contrast inherited foreground. Reported to root/UI lead for palette-aware correction. The normal practice screenshot has fully readable anchor/support and unobstructed visible exits. Maximum-type home screenshots currently show the scrolled action/family region; the rerun also captures the initial instruction region.


Native geometry qualification: the same unmodified AX tree reports standard top toolbar controls as 48×36 / 58×36 despite the source's label-side 44-point minimum. Therefore AX frame height alone is not an effective touch-area measurement. The suite asserts named/hittable actions and exercises them; captured bounds remain review evidence. It does not require replacing native toolbar styling solely to enlarge an AX rectangle.


## Latest native rerun — 2026-11-06 23:56 to 2026-11-07 00:05

Command: `scripts/test-simulator.sh 17BB6E55-DB12-4182-BD8C-BD1E43A3AE08 -only-testing:NowMindfulUITests`.

**11/11 passed, 0 failures, 0 skips; 518.206 seconds.** `xcodebuild` freshly rebuilt the app/Metal/widget/test targets and exited 0. The result summary confirms iPhone 16 Pro / iOS 27.2 runtime build `24B8117`, arm64. No source file in the before/after manifests changed during execution. No production code was edited by QA, and no long-soak, review or small-phone simulator was used.

Artifacts: `artifacts/untimed-v2-ui/20261106-235645-34473/` contains `TestResults.xcresult`, `test.log`, `summary.json`, identical `source-before.json`/`source-after.json` hash mappings, all exported native `attachments/`, 24 named native `screenshots/`, before/after practice AX trees, `real-dwell-duration.txt`, `native-control-bounds.json`, and `cta-pixel-contrast.json`.

The dwell case completed all three real 25-second waits. Its monotonic measurement was **92.5188268750062 seconds** including intervening native assertions; the same anchor/support remained unchanged at every checkpoint, with no countdown/progress/step/duration/completion/resume labels or auto-end. Entry and final AX trees and screenshots are preserved. The footer exit then returned directly to the tab UI.

The repaired footer exposes distinct `session.guidance` and `session.end` identifiers and responds to actual taps. Native AX bounds are 74.67×44 and 184×62 points at normal type; 231.33×58.67 and 294.33×77.33 at maximum accessibility type. Standard toolbar AX frames remain 36 points high; this report does not equate their visual AX bounds to the platform's effective touch area.

Guidance, sources, background/foreground and close produced exactly one opened history row; reopening genuinely added exactly one more. Rows had the practice title and opened date, without duration, completion or score. Clearing history left favorites intact. Appearance/global motion/haptics and favorite state survived process restart. Warm routes used the native system URL API with no app relaunch helper, including an open root sheet, a nested practice guidance sheet and first onboarding.

Visual inspection of key current native captures confirms fully readable stable practice instructions and unobstructed exits at normal and maximum accessibility sizes. `18-practice-max-accessibility-type.png` shows the complete anchor, support, guidance and exit in one viewport. `17a-home-instruction-max-accessibility-type.png` preserves the initial invitation region; the separate home capture shows the scrolled action/family controls. `06-practice-after-real-75-seconds.png` has continuous artwork through the footer region without the prior hard field edge. Current light/dark CTA captures show the intended foregrounds: measured solid-pixel contrast is **6.58:1** for white on cobalt and **7.48:1** for ink on light blue, correcting the earlier 1.95:1 light-theme failure. These measurements apply to the sampled button fills/text; they are not a claim about every composited image pixel.

| Native acceptance case | Passed seconds |
| --- | ---: |
| `testAOnboardingNeedsNoOptionalSetupAndPersists` | 14.640 |
| `testBInvitationFamilyChoiceStableAndDoesNotCreateHistory` | 28.009 |
| `testCAnchorAndSupportRemainUnchangedAfterRealSeventyFiveSeconds` | 117.512 |
| `testDOptionalUnnumberedGuidanceReturnsToSameCue` | 21.313 |
| `testETextAndMotionActionsAreAccessibleAndPerVisit` | 52.588 |
| `testFOneOpenedVisitAcrossSheetsBackgroundAndImmediateClose` | 66.480 |
| `testGFavoritesAppearanceMotionAndHapticsPersistAndHistoryClearsSeparately` | 71.172 |
| `testHColdPracticeURLAndTrueWarmRoutesCoordinateOpenSheets` | 45.762 |
| `testIWarmRouteDuringFirstOnboardingPersistsItsDismissal` | 20.028 |
| `testJMaximumAccessibilityTypeKeepsInstructionAndExitReadableAndReachable` | 30.243 |
| `testKLocalLibraryEvidencePrivacyAndUnifiedLockscreenHelp` | 50.460 |

### Exact tested source hashes

The complete manifests cover all recorded app/shared/widget/test/tooling files. Critical implementation and acceptance inputs:

| File | SHA-256 |
| --- | --- |
| `App/UI/PracticeView.swift` | `d2c6d2e571ce161bb9058d0db382b71ba5fcb89310298b97e64c35a8cda548fd` |
| `App/UI/Theme.swift` | `b1997a7c6bd00cf1520cce8013988b35899e00997e3e7140ee87b9892540acd7` |
| `App/UI/RootView.swift` | `4964ef38fcdbb849757d5e65a9c80fd3cfdafe3ac4bd9520fddd09949e7fc2b0` |
| `App/State/AppModel.swift` | `d9b26e1d51acb6b5f0efb7fe1cd9bffea0a01840f0b3c6b4e479c83b06279d34` |
| `App/State/PracticeSession.swift` | `c050a0063be31a12944a79699414315d63df0f4744a128d8e1f0b0edefb5c209` |
| `App/UI/PresenceField.swift` | `6ce4ca4daa03c6037fbd31903224bb12c023267312c77cfbe4aac9f3f1afd3bb` |
| `App/Services/MotionDriver.swift` | `5d545073cec4a732c5b0dd2e8a541740bdbc5e01dc071e3cb284777814bd1248` |
| `App/Shaders/PresenceLight.metal` | `43c6d28e495d5e4d872720dad5f2024255aa6878d1b6e3c887c6f78faf1f836d` |
| `Shared/Resources/practices.json` | `92925e894c0b071020af1751865af21131d882e5c1372af4b285937228d69510` |
| `Tests/UITests/NowMindfulUITests.swift` | `3273cebe9bd9d1248a632f8557d22eb1a796bee131a1eb5d38572d5cbe13a3e0` |


### Remaining evidence boundaries

The UI suite verifies accessible motion actions and persistence, not artwork pixel freezing, reduced-motion zero-change, frame pacing or a long ActivityKit soak; those require their own native evidence. Source scans find no app network-client or ordinary notification-authorization APIs. Bundled flows ran without opening external source links, creating an account, requesting notification permissions or starting Live Activity. Host-shared simulator connectivity was not disabled, so fully disconnected offline runtime remains unverified. VoiceOver spoken/gesture navigation and physical-device behavior remain deferred. This run covers the QA iPhone 16 Pro; small-phone acceptance is a separate root-owned check.
