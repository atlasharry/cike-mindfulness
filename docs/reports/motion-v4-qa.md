# Living motion v4 — native QA

**Release 1.0.0 (4): early capture passed; all four bounded motion cases passed after a test-only Settings activation correction; unchanged ordinary eleven-case regression passed 11/11.** Actual visual evidence is retained separately from numeric gates. No production source was edited by QA. Preview0165 was untouched. QA17BB was restored to Light / Large / Reduce Motion OFF and released.

## Native results

| Case | Result |
| --- | --- |
| Early breath + family switch | Pass, 73.193 s; 20-second Home and practice breath observations, stable cue, direct exit, one visit. |
| A · six Home families | Pass, 155.727 s; six real 20-second windows, substantial early and late artwork movement, unchanged invitation, zero history records. |
| B · six practice families | Pass, 192.559 s; six real 20-second windows, stable anchor/support, no task state, exactly six opened visits. |
| C · quick switching and lifecycle | Pass, 58.556 s; eight public taps with observed spacing around 0.40–0.43 s, manual freeze and hidden-text freeze with exact zero pixel changes, continue/background/foreground movement, stable cue and one visit. No faster input rate is claimed. |
| D · real OS reduction/global off/optional haptics | Corrected rerun pass, 79.167 s; real Reduce Motion and global motion-off yield exact static artwork; disabling reduction restores motion; breath haptics default off, independent from entry haptics and persistent; two genuine visits. |
| Ordinary native suite | 11/11 pass, zero failures/skips, 527.608 s, fresh Release compilation; real stable-cue dwell 92.51035 s. Existing UI test source unchanged (`3273cebe…`). |

The original A–D run had **3 passes / 1 failure**: D passed reduction-on/static-pixel checks but attempted its switch-off before the native Settings app-switch had settled. Its dispatch log still waited on the mindfulness app. A first targeted correction exposed the same race at initial activation when Settings already retained its Motion page. The final test-only batch waits for Settings foreground plus one real second at entry/off/defer, retaining every setting-value and pixel assertion. Only D was rerun. Original failures, movies, AX trees and source are retained; this is not a production motion fix. App/Shared/Widgets/Config sources and the original Release app/Metal binaries remained unchanged through the harness rebuilds.

## User/reviewer evidence

Early compact full-frame native movie (4.8 MB): `artifacts/motion-v4-qa/20261107-091221-early/breath-practice-actual-20s-compact.mp4`. Its 1742 decoded source samples were resized/re-encoded at unchanged original PTS; no interpolation, time scaling, inserted frames or frame-rate override. The original 54 MB passthrough MP4 and complete simulator MOV are preserved.

All twelve **actual 20-second** family clips:
`artifacts/motion-v4-qa/20261107-091840-full/movies/compact/{home,practice}-{hands,feet,breath,sound,sight,emotion}-20s.mp4`.
Full-frame passthrough originals, raw A–D recordings and per-export timing/sample metadata remain alongside. Recorder nominal frame rate is not an app frame-pacing measurement or a phone-performance promise.

- `home-six-families-settled-0-1-2.png` and `practice-six-families-settled-0-1-2.png`: cropped actual frames from post-settlement observation windows. They are **not first-second entry evidence** or a replacement for full-phone playback.
- Early `family-switch-0-.25-.5-1-2-native.png` and `practice-entry-0-.25-.5-1-2-native.png`: full-screen actual interaction frames. The defined origins are first sampled new-cue/handoff at raw PTS13.295 and first incoming ordinary cover frame at PTS36.100, respectively; not hardware touch times. Every actual returned PTS is saved.
- `action-marker-frames/`: 60 native frames across all twelve action markers, plus contact sheets and explicit origin notes. These use the recorded XCTest marker clock; the recorder-start offset is not calibrated as a touch-latency instrument. Requested quarter-second offsets are never relabeled as exact frame timestamps.
- Early `breath-native-0-1-2-4-6-8-strip.png`: visible open/closed volume/tilt changes in a settled breath window. It begins around raw PTS38 after entry, not at the initial press.

Independent frame-based review: [motion-v4-perceptual-review.md](motion-v4-perceptual-review.md). It found recognizable form/position changes across all twelve sampled two-second windows; feet was most restrained. It also observed low/empty family-switch samples at origin and +0.232 s, recognizable petals by +0.497 s, and clear petal expansion within two seconds of incoming cover visibility. Those are sampled observations, not inferred frame duration or a proven software defect. Continuous pacing, comfort and turns still need full movie/user judgment; the reviewer tools did not continuously play MOV/MP4. **ROI pass alone never establishes perceptibility.**

## Quantitative support, not a perception score

Artwork ROIs exclude the main invitation and action buttons (a static selector heading may touch Home’s lower crop). First/two-second screenshot timings are recorded as actual capture brackets. Early two-second gates require ≥3% pixels changing by ≥8 RGB levels and mean absolute RGB delta ≥1.5; late samples at17/18.5/20 seconds reject an initial-wake-only animation. Every window passed. The observed two-second changed fraction ranged 0.337–0.923 and mean absolute RGB change 5.98–32.72. Exact static checks used native screenshots, not lossy movie frames. No scene was forced active and no animation time or screenshot timing was fabricated.

## Provenance and scope

Early/full/corrected-D directories contain xcresults, complete logs, original source, marker UTC/monotonic data and before/after source/binary hashes. Twelve 20-second exports and 60 early-action frames were produced without another device run. No hour/eight-hour run was repeated. Optional haptics were tested only as settings/guards; simulator evidence cannot establish tactile quality or physical onset.

The ordinary regression is at `artifacts/motion-v4-qa/ordinary-regression/20261107-094507/`: fresh Release App and extension metadata1.0.0(4), 24 named native screenshots, AX trees, xcresult, binary hashes, immutable runtime-input audit and restored OS state. It ran on QA17BB using isolated `LivingMotionRegressionDerivedData`. Normal user preferences stayed untouched because app flows use the isolated `--ui-testing` suite.

Key current source hashes:

| Source | SHA-256 |
| --- | --- |
| `App/UI/RootView.swift` | `f09b3876431a226ddb7eb70042ddead6569bf7c956539cbb90a32a85fadaab12` |
| `App/UI/PracticeView.swift` | `90ab2569bc63a6b67f87297389d308b138adc7f94c97c763c2688fc9e0c39d21` |
| `App/UI/PresenceField.swift` | `33214c5627c486ab277ac4b0cc2ff3aff115b27c06f1f3100bee62a821e6534e` |
| `App/Shaders/PresenceLight.metal` | `baebe9e1d6dfa861eee4451df70d469c47e0b685ed4ddbe8de0a79ca5b01454f` |
| `Shared/Core/PresenceRhythm.swift` | `be55894fdb7c7879bc4941e5ca5de89c067b0be4733a1559c43193217fe72e29` |
| `App/Services/BreathHapticFeedback.swift` | `5fb623887524a955e535d00123bb7979731fd65afe3136067fe3290028468c5d` |
| `Tests/SystemSurfaceTests/LivingMotionTests.swift` | `73ff2fce11ccaee65eabca2ecf61badb3c45731de365d2bcf85825101a57b16c` |
| `Tests/UITests/NowMindfulUITests.swift` | `3273cebe9bd9d1248a632f8557d22eb1a796bee131a1eb5d38572d5cbe13a3e0` |
