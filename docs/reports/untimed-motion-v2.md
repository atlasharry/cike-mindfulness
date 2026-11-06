# Untimed V2 — native motion and interaction evidence

2026-11-07, approximately 00:17–00:23 Asia/Shanghai. **Four focused native tests passed, zero failures or skips.** This evidence uses the integrated untimed app, `PresenceField` Canvas/Metal artwork, and the existing `MotionTimeline` driver. No production source was changed for this task.

## Scope and provenance

- Simulator: iPhone 16 Pro, iOS 27.2, QA `17BB6E55-DB12-4182-BD8C-BD1E43A3AE08`, 1206×2622 capture pixels.
- QA was taken only after the independent untimed acceptance agent finished its 11-case run. Review, small-phone and eight-hour soak devices were untouched.
- Entry always uses ordinary `app.launch()` → `home.family.breath` or `home.family.emotion` → `home.start`. No cold URL launch, injected animation time, environment override, or ImageRenderer composition is used.
- Added only `Tests/SystemSurfaceTests/UntimedMotionTests.swift`, this report, and `artifacts/v2-motion/`; regenerated the project once to include the test file.
- All 33 inventoried source/config/test files remained byte-identical throughout build and testing. `source-provenance-before.json` and `source-provenance-after.json` contain their SHA-256 hashes; the latter records an empty changed-file list.
- `build-provenance.json` records the actual executable, debug dylib, compiled Metal library, assets, catalog and embedded-extension files used by the tests.

Key source hashes:

| Source | SHA-256 |
| --- | --- |
| PresenceField.swift | `6ce4ca4daa03c6037fbd31903224bb12c023267312c77cfbe4aac9f3f1afd3bb` |
| PresenceLight.metal | `43c6d28e495d5e4d872720dad5f2024255aa6878d1b6e3c887c6f78faf1f836d` |
| MotionDriver.swift | `5d545073cec4a732c5b0dd2e8a541740bdbc5e01dc071e3cb284777814bd1248` |
| PracticeView.swift | `d2c6d2e571ce161bb9058d0db382b71ba5fcb89310298b97e64c35a8cda548fd` |
| RootView.swift | `4964ef38fcdbb849757d5e65a9c80fd3cfdafe3ac4bd9520fddd09949e7fc2b0` |
| UntimedMotionTests.swift | `840e8c9603e69c4887498f4a040b3441b08d80c0479e76fea0435757a3ba34fc` |

Actual app-code dylib hash: `8217dbd1999d48a76158e2c1875034a4293af8fc0127d476ce281d485584aa66`. Compiled Metal library hash: `b87275e236a8377a2ae3a46ad0383f8df5a707f3db33ac7e05868c90d392c3bd`.

## What passed

1. **Petal field, stable invitation:** ordinary home-family entry, moving artwork over more than 22 real seconds, identical anchor/support labels at each sample, and no countdown/progress/completion controls or numeric countdown labels.
2. **Flow field, stable invitation:** the same checks for the emotion family. The broad light field visibly changes shape and position; it is not a static image or a timer-only screenshot difference.
3. **User freeze, continue, background and interactions:** `session.more` → `session.toggleMotion` freezes actual artwork pixels; the continue action restores movement; Home/background followed by activation automatically restores movement without a resume action. The same anchor/support remains. Bookmark value changes and changes back, and `session.end` returns directly to the home invitation.
4. **Actual OS Reduce Motion:** Settings → Accessibility → Motion → Reduce Motion ON freezes the actual app field. Turning the real system setting OFF, returning to the app, and taking another pair of captures proves automatic movement without any practice resume action. The OS setting was restored OFF; a final simulator defaults read returned `0`.

The old `MotionRuntimeTests` were not run: they refer to the removed timed prototype. These new tests do not look for or emulate a task clock, interrupted-session state, or manual task resumption.

## Pixel evidence

Each capture computes the artwork region from native element geometry: below `session.support` plus 32 points, at least 39% down the screen, and above `session.guidance` minus 32 points, with 20-point side margins. All captured pairs resolve to `(60,1022)-(1146,2055)`, containing **1,121,838 pixels**. The region excludes navigation, system clock, invitation text, guidance, exit buttons and all other controls. Region JSON is attached next to each native PNG. Crops are rasterized before test comparison so row padding cannot include unrelated screen pixels.

| Check | Actual screenshot separation | Changed artwork pixels |
| --- | ---: | ---: |
| Petals, start → middle | 12.642 s | 826,551 |
| Petals, middle → end | 16.912 s | 842,230 |
| Flow, start → middle | 12.588 s | 1,020,575 |
| Flow, middle → end | 16.911 s | 1,103,595 |
| Foreground motion | 5.616 s | 792,307 |
| Manual freeze | 5.524 s | **0** |
| Continue after manual freeze | 5.565 s | 804,051 |
| Automatic foreground return | 5.564 s | 767,029 |
| Real OS Reduce Motion ON | 6.623 s | **0** |
| OS Reduce Motion OFF | 5.554 s | 970,379 |

The observation intervals include XCTest element lookup/capture overhead; the numbers above come from native attachment timestamps. Exact metrics, source filenames and regions are in `artifacts/v2-motion/pixel-evidence.json`, reproducible with `compare_pixels.py`.

## Native recordings and images

All are actual simulator-display recordings, started after a matching native XCTest event. No frame synthesis or direct-time rendering is involved.

- [Petals, 20.0067 seconds](/Users/bytedance/Desktop/正念/artifacts/v2-motion/petal-native-20s.mov): 45,792,824 bytes. Anchor and support remain unchanged while the layered petals move.
- [Flow, 20.0117 seconds](/Users/bytedance/Desktop/正念/artifacts/v2-motion/flow-native-20s.mov): 37,321,789 bytes. The continuous luminous field moves below the same stable invitation.
- [Family entry and motion controls, 55.0017 seconds](/Users/bytedance/Desktop/正念/artifacts/v2-motion/native-interactions.mov): native family-selection/entry sequence, the menu's freeze and continue actions, and the deliberate background/foreground transition.
- [Bookmark and direct exit, 10.0117 seconds](/Users/bytedance/Desktop/正念/artifacts/v2-motion/favorite-and-exit-native.mov): bookmark replacement and direct return to the home invitation are visible in the first approximately four seconds. The raw clip then includes XCTest terminating the app during teardown; that later system transition is not caused by the user-facing exit button.

Frames at 1, 10 and 19 seconds are extracted from both main movies with AVFoundation in `petal-video-frames/` and `flow-video-frames/`, with representative first/last frames visually inspected. Additional interaction/bookmark frames are also preserved. `ExtractVideoFrames.swift` and the video metadata text files make extraction repeatable. The container's nominal frame rate is not a measured app rendering/energy performance claim.

There are **26 native PNG screenshots**, including family selection, field samples, bookmark state, immediate exit and the real OS Reduce Motion switch states, plus per-capture region text files and XCResult manifests.

## Reproduction and durable results

All artifacts are under `artifacts/v2-motion/`. The four complete test bundles are `petal.xcresult`, `flow.xcresult`, `lifecycle.xcresult`, and `reduce-motion.xcresult`, with matching `*-test.log` files. Each reports one passing test, zero failures/skips. Build log: `build-for-testing.log`; build directory: `build/V2MotionDerivedData`.

From the repository root, using a fresh result-bundle destination:

```bash
xcodebuild -project NowMindful.xcodeproj -scheme NowMindfulSystemSurfaces \
  -configuration Debug -sdk iphonesimulator \
  -destination 'platform=iOS Simulator,id=17BB6E55-DB12-4182-BD8C-BD1E43A3AE08' \
  -derivedDataPath build/V2MotionDerivedData -parallel-testing-enabled NO \
  -only-testing:SystemSurfaceTests/UntimedMotionTests \
  CODE_SIGNING_ALLOWED=NO test

python3 artifacts/v2-motion/compare_pixels.py
```

For native movies, execute petal/flow tests separately with fresh log filenames and run `scripts/capture-simulator-motion.py --duration 20` concurrently, using markers `v2-petal-video-start` and `v2-flow-video-start` respectively. The test keeps its stable practice view visible long enough for the complete 20-second recording.

## Boundaries

This closes native motion, user-freeze, automatic foreground-resume and real OS Reduce Motion evidence for the tested V2 source. It does not establish physical-device smoothness, battery cost, sustained thermal behavior, or a full accessibility audit. Light/dark layout review and the longer untimed/extension/soak acceptance are separate tasks. No commits were made; QA was released booted and idle after the final test, with Reduce Motion OFF.
