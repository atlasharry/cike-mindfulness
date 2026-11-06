# V2 transition and quiet-footer native QA

Tested snapshot: 2026-11-07 01:12–01:17 Asia/Shanghai. Native iPhone 16 Pro / iOS 27.2 (`24B8117`), QA `17BB6E55-DB12-4182-BD8C-BD1E43A3AE08` only.

**Functional acceptance: 4 passed, 0 failed, 0 skipped, 280.351 seconds.** Fresh app/widget/Metal/system-test compilation succeeded. All source/config/test SHA-256 mappings remained unchanged throughout the run. No production source was changed by QA. The project was regenerated once, with root coordination, to include the new focused test file; all test/build work used `build/TransitionDerivedData`. Other simulators and the dedicated eight-hour soak were untouched.

**Visual disposition: the Home zoom works, but I recommend ordinary presentation for the quiet interaction direction.** Actual recorded Home entry/exit shows a short rounded, inset panel and overlapping Home/practice invitations during the crossfade. It reads as opening/closing a card before becoming full-screen. Library entry uses an ordinary bottom-up cover without the same duplicate invitation. No black flash was observed in the inspected native frame sequences. This is a visual recommendation, separate from the passing state/routing tests; root owns whether to retain the prototype.

## Native evidence

Directory: `artifacts/transition-qa-v2/20261107-011213/`.

- `TestResults.xcresult`, `test.log`, `summary.json`, exact `command.json`, and exported `attachments/`.
- Four raw simulator `.mov` files, one per test; recordVideo started at the real XCTest case start and stopped at its real completion. Their `.recording.log` files confirm recording started/completed; `video-events.json` preserves recorder lifecycle times. No frame rate was overridden and no frames or delays were synthesized.
- 30 named native `screenshots/`, native AX snapshots/history UUIDs, and normal footer geometry attachments.
- `source-before.json` / `source-after.json` contain identical complete recorded source hashes. `built-app-provenance.json` records hashes of the built executable, debug dylib and Metal library.
- `first-home-entry-frames/`, `entry-exit-comparison-frames/`, `queued-route-frames/`, and `short-drag-frames/` contain frames extracted from the raw recordings through AVFoundation. Their `frames.json` files report actual video presentation timestamps. Contact sheets resize those actual frames for review; repeated actual timestamps reflect held/static video frames, not invented interpolation.

Raw A movie: `testAHomePetalFlowRestorationAndOrdinaryEntryComparison.mov`. First Home petal entry is around actual PTS 11.8–12.6 seconds; the panel corners/overlapping text are visible at 11.972–12.387. The corresponding flow entry is around 45.99–46.43; petal and flow exits also crossfade over Home. Library ordinary entry is around 69.94–70.40. Cold URL shows a brief launch background/Home frame, then ordinary practice cover; it does not borrow Home zoom. These recordings show the actual native presentation rather than assuming a modifier is active because it compiled.

## Focused results

| Case | Result | Observed acceptance |
| --- | --- | --- |
| A · Home petal/flow and ordinary-entry comparison | Pass · 95.001 s | Hands and sound Home invitations restore exactly after entry/exit; a repeated open is a new genuine visit; guidance says `收起引导` and returns to unchanged cue. Home ×3, Library ×1 and cold URL ×1 produce exactly five history rows. |
| B · queued different/same-ID URLs from nested guidance | Pass · 51.366 s | Real system URL delivery dismisses Home-origin cover and its guidance before opening the requested practice. Different ID and same ID both work; returning restores the selected Home cue. Four actual presentations yield four records. Native movie confirms queued destinations use ordinary bottom-up covers, including same-ID routing. |
| C · public partial dismiss/release | Pass · 55.983 s | A short downward drag visibly begins interactive dismissal and then returns to full-screen. Text-hidden, favorite and manual-freeze choices survive; restoring text yields the original cue; one record remains. |
| D · actual OS Reduce Motion before/live | Pass · 78.001 s | An initial Reduce Motion-on entry works. A second Home entry starts with motion enabled; live OS ON/OFF changes preserve hidden text and the same cue without duplicate records. Exactly two actual presentations produce two records. The OS setting is restored OFF. |

## Interactive cancellation: actually demonstrated

C uses only public `XCUICoordinate.press(forDuration:thenDragTo:withVelocity:thenHoldForDuration:)`: a 74-point downward drag, requested velocity 90, brief hold and release. It does not use private touch injection or claim a reverse gesture was performed.

In the raw C movie, actual PTS **26.190–26.922** visibly moves and shrinks the practice into a rounded inset surface, revealing Home behind it; PTS **27.392–27.693** returns it to full-screen. Thus this is a demonstrated partial dismissal followed by cancellation, not a no-op swipe inferred from unchanged state. Before/after AX captures and local per-visit choices remain intact; history contains exactly one opened UUID. Hardware haptic repetition was not measured.

## Quiet footer and text controls

The updated normal footer is unfilled text: `多一点引导` and `到这里就好`. Native AX bounds are **74.67×44** and **84.33×44** points; both were tapped successfully. Guidance's `收起引导` dismisses only the sheet and preserves the anchor/support. Text hide/show succeeds in the flow scene and is included in the actual A movie.

The A movie shows a short local field change around the text-visibility action, but continuous ambient movement and the reading-layer fade also change pixels. This run therefore does not independently attribute each changed pixel to the reaction counter or prove an exact one-shot response envelope. Source inspection confirms one increment on a real visibility change and no increment for no-op requests; precise renderer gating/pixel-freeze claims remain with the separate native motion report.

## Evidence limits

This is native iOS 27.2 runtime acceptance. iOS 17–26 ordinary-cover compatibility is compiler-checked by the UI owner, not runtime-tested here. No civil-time suggestion-boundary was crossed or injected; source restoration was tested with explicit selected families and queued routes. Maximum accessibility type/dark craft captures are separate root-owned visual checks, rather than silently inheriting acceptance from the preceding filled-footer build. This task did not rerun the eleven baseline tests or duplicate all persistence/core migration tests. Offline connectivity was not disabled. No account, ordinary notification permission, external source navigation or ActivityKit session was started.

## Exact tested hashes

The complete manifests are the authoritative inventory; key inputs:

| Source | SHA-256 |
| --- | --- |
| `App/UI/RootView.swift` | `0908e6b3781e7133bb711346c705a93581d3913a6a7e4b1eec8f8b14c0eb0e0a` |
| `App/UI/PracticeView.swift` | `0439273b14918b8a7192909c16d5ca93777779e21c18cec8b70ad85961f0db58` |
| `App/UI/PresenceField.swift` | `658604c2f1d9df35ee009627cd9f17666cea375612fe34307f5b230a06d366b2` |
| `App/Services/MotionDriver.swift` | `5d545073cec4a732c5b0dd2e8a541740bdbc5e01dc071e3cb284777814bd1248` |
| `App/Shaders/PresenceLight.metal` | `66c88f30abd60316df97fc132f8a011342e10d405381378efa78066de0c6b04f` |
| `App/State/AppModel.swift` | `d9b26e1d51acb6b5f0efb7fe1cd9bffea0a01840f0b3c6b4e479c83b06279d34` |
| `App/State/PracticeSession.swift` | `c050a0063be31a12944a79699414315d63df0f4744a128d8e1f0b0edefb5c209` |
| `Tests/SystemSurfaceTests/TransitionCraftTests.swift` | `4aec3415f19826c7b15c935f8c94466d7e99113808416a12cad068f6942a0963` |
| `NowMindful.xcodeproj/project.pbxproj` | `3260b4ce56962c6b186c22cb1ff1d2ed3b8e183c14be1f2f7825901d988efb8b` |


## Subsequent product decision

Root rejected and removed the Home zoom after the visual review. The four passing prototype tests and demonstrated interactive cancellation above remain historical evidence only. The current ordinary-cover acceptance and corrected light/dark materials are documented in `docs/reports/craft-qa-v2.md`; do not treat prototype zoom/cancel behavior as shipped.
