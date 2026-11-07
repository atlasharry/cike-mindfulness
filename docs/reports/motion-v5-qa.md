# Soft motion build5 — native QA

**Release 1.0.0 (5): early native case passed 74.497 s; final A–D passed 4/4, zero failures/skips, 513.812 s.** Exact root-provided `SoftMotionDerivedData` Release xctestrun was used with test-without-building. Runtime, test and compiled-app/Metal hash inventories remained unchanged through both runs. No source/project/test edits or additional hour/soak runs were performed.

QA17BB only; Preview0165 remained untouched. QA was restored to Light / Large / Reduce Motion OFF and released. The unchanged ordinary11 passed on initial build4; it was not repeated here because no new functional concern appeared and root retained ownership of any final basic regression. That older result is not silently relabeled build5.

## Immediate user evidence

Directory: `artifacts/motion-v5-qa/20261107-102409-early/`.

- `handoff-and-entry-normal-time-compact.mp4`:3.5 MB, 15 s, hands→feet→sound→breath plus entry. Two **normal-time native segments** (source 6.7–17.2s and37–41.5s), with a direct editorial cut omitting the intervening Home observation. No acceleration, interpolation or generated transition. Complete original MOV and passthrough version retained.
- `soft-breath-actual-20s-compact.mp4`:4.5 MB, actual 20 s native practice hold. All decoded native samples retain their original PTS during spatial resizing/re-encoding; no inserted frames or FPS override. Full passthrough MP4 and original MOV retained.
- `soft-breath-native-0-1-2-4-6-8-strip.png`: actual settled practice frames around raw40–48s, not entry latency. Sampled closed poses retain broad curved faces rather than the preceding narrow fan-like pose, while the open/closed volume change remains clear.

## True handoff comparison

`hands-feet-0-.25-.5-1-2-native.png` uses origin rawPTS9.193, the first sampled current feet cue. `sound-breath-0-.25-.5-1-2-native.png` uses rawPTS13.837, the first sampled current breath cue. Actual returned PTS and origin definitions are saved beside the original full-screen frames. These are visible-response origins, not hardware touch timestamps.

In both inspected native sequences the old recognizable artwork remains when the new cue/selection appears, then overlaps the incoming material. The sampled low/empty field from build4 is absent. Hands→feet shows the old cups over the emerging lower bowl; sound→breath retains the wave while rounded petals appear. There is no duplicated invitation text. Source inspection also confirms the Start action remains `model.start(model.suggestion)`; artwork retention does not retain old practice data. The early case entered the newly selected breath practice and preserved its exact cue and one opened record. It does not claim a separately measured Start tap during every millisecond of the overlap.

The auxiliary frame audit examined86 hands→feet and87 sound→breath encoded native frames in1.1 s transition windows. Minimum artwork-ROI color coverage distinct from the blank margin was57.7% and43.6%, versus5.5% at the old build4 low-field point using the same ROI/threshold. This supports retained material through the recorded windows, but is **not a perceptual classifier or proof about unrecorded instants**; old visually empty samples still contained faint color. Direct native frames/movies are the primary gap evidence.

`entry-0-.25-.5-1-2-native.png` starts at first sampled incoming ordinary cover rawPTS37.392. The normal full-screen cover and subsequent broad-petal wake remain visible. No whole-page zoom was reintroduced.

## Final bounded suite

| Case | Result |
| --- | --- |
| A · six Home families | Pass 155.248 s; six actual20s observations, early/late movement gates, stable text and zero practice records. |
| B · six practice families | Pass 193.008 s; six actual20s observations, stable anchors/support, direct exit and exactly six opened visits. |
| C · quick switching/lifecycle | Pass 57.814 s; public taps about0.40–0.42s apart, faster than the declared0.60 s handoff; stable final selection/cue, repeated family returns, exact manual/hidden-text freeze, continue/background/foreground movement and one record. The exact adjacent hands→feet→hands path was not added to the frozen C sequence. |
| D · gating/preferences | Pass 107.743 s; real OS Reduce Motion/global motion-off freeze exactly; off→permitted motion resumes; breath haptics default-off/independent/persistent, two visits. Existing corrected Settings-foreground settlement helper retained unchanged. |

Directory: `artifacts/motion-v5-qa/20261107-103006-full/`. It contains full xcresult, logs, native marker metadata, metrics, raw A–D movies, before/after provenance,12 actual20s full-frame family MP4s and12 compact copies at `movies/compact/{home,practice}-{hands,feet,breath,sound,sight,emotion}-20s.mp4`. Current six-family settled0/1/2 strips are in the run root. Actual output PTS/duration and native-sample preservation are recorded in per-export JSON files. Recorder nominal frame rate is not measured app FPS.

Automated ROI gates remain unchanged: ≥3% pixels differing by≥8 RGB levels and mean absolute RGB delta≥1.5 in nominal two-second and late17–20s observations. Native screenshot capture brackets are recorded; no fake quarter-second screenshot timing or forced-active scene is used. Numeric gates alone do not certify naturalness, continuous comfort or first-second perceptibility.

## Scope

The inspected frames support broader closed faces, retained motion amplitude and overlapping handoffs without the earlier sampled blank. Actual MP4 playback is supplied for root/user review; this report does not pretend the model continuously played those movies or certify hardware fluidity/haptic feel. Independent review remains separately attributed. No physical-device action, normal-user preference reset, account, ordinary notification permission or ActivityKit start occurred.

Key tested source hashes:

| Input | SHA-256 |
| --- | --- |
| `App/UI/PresenceField.swift` | `b97759b98746be262820c181e08ff5c51748f8ef457102384e296ab287d34b7e` |
| `App/UI/RootView.swift` | `770580132470c07809c90a0eef567d797e5624c141faf3f0953164c932f934cc` |
| `App/UI/PracticeView.swift` | `90ab2569bc63a6b67f87297389d308b138adc7f94c97c763c2688fc9e0c39d21` |
| `App/Shaders/PresenceLight.metal` | `baebe9e1d6dfa861eee4451df70d469c47e0b685ed4ddbe8de0a79ca5b01454f` |
| `Shared/Core/PresenceRhythm.swift` | `be55894fdb7c7879bc4941e5ca5de89c067b0be4733a1559c43193217fe72e29` |
| `Tests/SystemSurfaceTests/LivingMotionTests.swift` | `3d1c4445e330bee21fd389c8675260194e051255f46597a987fc8c7a9559e968` |
