# Motion v4 — diagnosis of the existing normal preview

2026-11-07. **The observed build3 Home and fresh practice are animating, but their short-interval visual signal is weak.** No verified MotionDriver lifecycle defect was found in these paths. This does not contradict the user's experience that the artwork looks static, and is not a perceptibility/quality pass.

## Untouched user preview

Only passive screenshots, process identification and relevant preference reads were performed on preview `0165D584-9827-4E54-BF93-2B3C434C3EA8`:

- Installed version: 1.0.0 (3).
- Running app PID: 79231; no `--ui-testing` or `--skip-onboarding` launch argument.
- Real system Reduce Motion: `0`.
- Normal `.standard` persisted preference: `motionEnabled=true`, appearance `system`.
- Visible surface: Home, sight family. No control was tapped, app relaunched, setting changed or data reset by this diagnosis.
- The screenshot sequence remains on the same invitation; the decorative field advances.

App rendering activity is inferred from actual changing artwork under the shipped guards. SwiftUI's private environment `scenePhase` was not instrumented or forced. A visible screenshot alone would not prove it, but the changing artwork establishes that this observed field's clock was advancing.

## Normal-launch practice and return, isolated QA

An exact copy of the preview's installed app was used on QA17. A separate observer project under `artifacts/motion-v4-runtime/normal-probe/` has **no app target/dependency** and builds only its UI observer. It launches with empty launch arguments, uses normal preferences, and does not pass `--ui-testing`, `--reset-state` or a URL. It performs ordinary Home sight selection → entry → close → Home return, capturing nominal 0/2/8-second pairs.

QA OS Reduce Motion was OFF and its normal `motionEnabled` preference was true. All nine capture points reported public `XCUIApplication.state == runningForeground`. Actual art changes occur on Home, in the fresh practice, and after returning Home. The observer's navigation/capture test passed; that test success alone is not treated as animation-quality acceptance.

Main executable SHA-256 matches between preview copy and QA installation:

`8411896fd7e11791890e67876e928f85af7fd546850818a135acb843680a2328`

This avoids testing the artist's in-progress v4 source by mistake. Preview was never used for interactive diagnosis. The isolated QA app was terminated on completion and QA was released.

## Short-interval evidence

Mean changes are absolute channel-value differences on the 0–255 scale. The areas are art-only: Home `(150,1350)-(1050,1950)`; practice `(60,1022)-(1146,2268)`. Controls, status-bar clock and invitation text are excluded.

| Surface | Short separation | Mean channel change | Longer separation | Mean channel change |
| --- | ---: | ---: | ---: | ---: |
| Passive user preview, Home sight | ~2.53 s | 2.48 / 255 | ~9.07 s | 5.94 / 255 |
| QA normal-launch Home sight | 2.12 s | 2.89 / 255 | 8.24 s | 9.37 / 255 |
| QA normal-launch practice sight | 2.09 s | 2.60 / 255 | 8.22 s | 7.72 / 255 |
| QA Home after practice close | 2.09 s | 3.64 / 255 | 8.17 s | 10.04 / 255 |

Preview timing is approximate from file timestamps around passive simctl captures. QA timing comes from native capture-start timestamps. Different crops and animation phases make these descriptive measurements, not a ranking of perceived quality.

Many pixels change by small amounts; for example, the preview's short pair changes 504,139 of 540,000 ROI pixels while averaging only 2.48 channel levels. **A large changed-pixel count therefore does not establish motion that users can readily see.** The 0/2/8-second native image comparisons show gradual displacement and tonal drift, consistent with the reported weak-motion impression.

[Normal-launch art comparison](/Users/bytedance/Desktop/正念/artifacts/motion-v4-runtime/qa-motion-comparison.jpg). Full native images, timestamps and exact metrics are retained in `artifacts/motion-v4-runtime/`.

## Conclusion and limits

- Disabled global motion or OS Reduce Motion is not the cause on the observed preview.
- The fresh QA practice and Home return do not demonstrate a stopped clock or stuck presentation gate.
- There is no evidence here to justify forcing active state, bypassing Reduce Motion, or modifying MotionDriver's clock/speed.
- The v4 material redesign should be judged by immediately perceptible movement during real normal usage, not merely by nonzero pixel differences over a long interval. Field speed/amplitude work remains with the artist.
- The user's existing practice was not opened or manipulated on preview, and any transient per-visit pause state in an unobserved practice was not inspected. This diagnosis does not prove every lifecycle path or family is defect-free.

`App/Services/MotionDriver.swift` was not edited; its SHA-256 remains `5d545073cec4a732c5b0dd2e8a541740bdbc5e01dc071e3cb284777814bd1248`. No main-project or production source change, setting override, preview interaction, unrelated preference dump or new goal was introduced.

Evidence: `preview-flags.json`, `preview-pixel-comparison.json`, `qa-flags.json`, `qa-pixel-comparison.json`, passive preview PNGs, native observer `.xcresult`/attachments, and `artifact-hashes.json` under `artifacts/motion-v4-runtime/`.
