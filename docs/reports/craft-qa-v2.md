# Current ordinary-cover and material native QA

The Home zoom prototype was removed. This report covers the restored ordinary native cover plus the current quiet footer, `收起引导`, text controls and latest material. The earlier prototype's 4/4 functional pass and real interactive cancellation remain historical evidence in `transition-qa-v2.md`; they do not describe a shipped zoom/cancel interaction.

**Current outcome:** ordinary Home entry/exit, exact cue/family restoration, repeated opened visits, true warm same/different routes from nested guidance, hidden-text/favorite/manual-freeze retention, direct footer exit and real OS Reduce Motion changes passed. The final six-family capture set contains **12 actual light/dark practice PNGs and 12 actual light/dark Home PNGs**. Dark evidence was accepted only after native Settings selection and rendered-pixel checks, as detailed below.

QA used only `17BB6E55-DB12-4182-BD8C-BD1E43A3AE08`, iPhone 16 Pro / iOS 27.2 `24B8117`, with `build/QAAfterCraftDerivedData`. No production file or project file was edited by QA in this round. No commit was made; the other simulators and dedicated eight-hour soak were untouched. QA is released with real appearance **Light** and Reduce Motion **OFF**.

## Functional run and ordinary transition video

Run: `artifacts/craft-qa-v2/20261107-013005/`.

Fresh app/widget/Metal/test compilation and the five-case run exited 0: **5 passed, 0 failed/skipped, 522.860 seconds**. The original fifth case's dark labels were subsequently found invalid; its automated pass was not accepted as dark-mode visual evidence. Only that capture case was changed and rerun; A–D were not repeated unnecessarily.

| Affected native case | Result |
| --- | --- |
| Ordinary Home petal/flow, Library and cold URL | Pass · 127.946 s. Home cue/family restores exactly; repeated opens plus Library/cold URL yield exactly five genuine records. Guidance says `收起引导`; quiet footer actions work. |
| True warm different/same-ID URLs from nested guidance | Pass · 51.667 s. Native system URL delivery dismisses old cover/sheet, shows requested practice and restores Home; four actual presentations produce four records. |
| Hidden/favorite/manual-freeze retention | Pass · 58.450 s. Guidance, background/foreground and text restoration preserve local visit choices and original cue; exactly one opened record. |
| Real Reduce Motion before and during ordinary covers | Pass · 75.597 s. Pre-enabled motion reduction and live ON/OFF changes preserve hidden text/cue; two actual presentations remain two records; OS setting restored OFF. |

The run contains two raw `.mov` files: `testAOrdinaryHomePetalFlowRestorationAndEntryComparison.mov` and `testBOrdinaryQueuedDifferentAndSamePracticeURLsDismissNestedSheet.mov`. Each is an actual `simctl io recordVideo` display recording bounded by real test start/end, with recorder logs. No frame rate or frame times were invented. A contains both petal and flow ordinary entry/exit, Library and cold URL comparison. Actual extracted-frame evidence is in `ordinary-home-entry-frames/`: PTS 11.000–11.298 shows the incoming page moving upward as a standard full-screen cover, without the rejected transient rounded/inset zoom panel or translucent duplicate invitation. This judgment is from inspected actual frame sequences, not a hardware frame-pacing claim.

`TestResults.xcresult`, `summary.json`, complete native AX attachments, 54 named diagnostic/acceptance screenshots and all logs are retained. `INVALID_DARK_CAPTURE_NOTICE.md` marks the original `craft-dark-*` images unusable as dark evidence. The initial before/after source inventory changed only in concurrent, separately owned `UntimedMotionTests.swift`, `VisualCaptureTests.swift` and `scripts/run-simulator.sh`; app/shared/widget production source and the owned test source were unchanged during this run. That qualification is recorded in `source-changes.json`.

## Authoritative light/dark family captures

Use **only** `artifacts/craft-qa-v2/appearance-final/20261107-020159/screenshots/` for the current complete light/dark set.

| Surface | Light originals | Dark originals |
| --- | --- | --- |
| Practice | `craft-light-practice-{hands,feet,breath,sound,sight,emotion}.png` | `craft-dark-practice-{hands,feet,breath,sound,sight,emotion}.png` |
| Home | `craft-light-home-{hands,feet,breath,sound,sight,emotion}.png` | `craft-dark-home-{hands,feet,breath,sound,sight,emotion}.png` |

Four labelled contact sheets in the final run root resize these originals for comparison. They are explicitly derivative contact sheets, not substituted native screenshots. Original PNGs remain unchanged. I inspected the actual dark practice set and current light Home set: instructions and direct exits remain legible/unobstructed; the latest feet, hands and emotion materials are present. Independent craft approval remains with the reviewer.

The corrected single capture case passed **243.848 seconds, 0 failures/skips**, using **test-without-building** and the existing exact app/Metal/test binaries. The log has no compile actions; `compiled-binaries-before.json` and `compiled-binaries-after.json` are identical. The complete recorded source mappings also remained identical for this final run.

Appearance is controlled by tapping the **real Settings → 外观 → 浅色/深色 radio control**, then checking native selection. The app's appearance preference is asserted as `跟随系统`. Every Home and practice capture checks actual blank-background pixels before accepting its theme label. Final native sample RGBs were `(245,245,248)` for light and `(17,25,37)` for dark; `actual-background-pixels.json` preserves all 24 samples. Native Settings AX/screenshots, host dark appearance JSON and the final restored-Light state are retained. No forced in-app appearance or injected SwiftUI color-scheme environment was used for this final set.

The app/extension binary used here still reports build **1**. This is deliberate, scoped visual evidence from the exact already-tested UI/material binary; it does **not** certify the later release-hygiene build 2 metadata or subsequent widget patch. Current UI/material source hashes match the tested visual implementation. Build-2/extension verification belongs to root's release checks.

## Appearance diagnosis and preserved failed attempts

The first capture method set `XCUIDevice.appearance` and asserted its getter. The getter reported dark, but native pixels stayed light. Independent `simctl ui` and `devicectl` dark commands also reported dark while native Settings still showed **浅色 selected** and both Settings and the app rendered light. The app preference decoded as `system`. This was not evidence of an app-specific Follow System defect.

The affected capture case was strengthened with native Settings selection plus real RGB checks. Its first corrected attempt **failed** the native dark-selection assertion; a targeted radio-coordinate probe also failed. These failures are retained under `appearance-corrected/20261107-014548/`, `appearance-diagnostic.xcresult` and `appearance-radio-probe.xcresult`. No assertion was removed to make them pass.

With root authorization, only QA17BB was shut down and booted once, after saving diagnostics and provenance. The post-reboot short probe passed real native dark selection and dark-rendered Settings/app checks (`appearance-post-reboot-probe.xcresult`); manual inspection confirmed actual dark rendering. Then only the affected family-capture case was rerun successfully. No production fix was needed. The temporary F diagnostic method was archived and removed; the owned test file now has five meaningful ordinary/craft cases.

The compiled capture-test source is archived at `artifacts/craft-qa-v2/compiled-appearance-capture-test-source.swift`. It differs from the final owned test source only by the unused diagnostic F method; `compiled-vs-current-test-source.json` verifies exact equality after removing that method, so the tested E case/helpers are identical.

## Exact current visual-source hashes

Full inventories and executable/Metal hashes live beside both result bundles. Key current inputs:

| Input | SHA-256 |
| --- | --- |
| `App/UI/RootView.swift` | `4964ef38fcdbb849757d5e65a9c80fd3cfdafe3ac4bd9520fddd09949e7fc2b0` |
| `App/UI/PracticeView.swift` | `0439273b14918b8a7192909c16d5ca93777779e21c18cec8b70ad85961f0db58` |
| `App/UI/PresenceField.swift` | `658604c2f1d9df35ee009627cd9f17666cea375612fe34307f5b230a06d366b2` |
| `App/Shaders/PresenceLight.metal` | `66c88f30abd60316df97fc132f8a011342e10d405381378efa78066de0c6b04f` |
| `App/Services/MotionDriver.swift` | `5d545073cec4a732c5b0dd2e8a541740bdbc5e01dc071e3cb284777814bd1248` |
| `App/State/AppModel.swift` | `d9b26e1d51acb6b5f0efb7fe1cd9bffea0a01840f0b3c6b4e479c83b06279d34` |
| `App/State/PracticeSession.swift` | `c050a0063be31a12944a79699414315d63df0f4744a128d8e1f0b0edefb5c209` |
| `Tests/SystemSurfaceTests/TransitionCraftTests.swift` | `4448fb538c1dc2b7c415d73c66efe277901ee71668eb43ed21cfb75bb1045cf6` |


This round does not re-claim the removed zoom, interactive cancellation in the ordinary cover, physical-device performance, VoiceOver spoken navigation, hardware haptics or network-disconnected runtime. Those are distinct from native UI/state/capture acceptance here.
