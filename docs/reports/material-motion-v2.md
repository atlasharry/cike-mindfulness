# Latest material — native motion evidence

2026-11-07. **Four native material tests passed** on review iPhone 16 Pro simulator `0165D584-9827-4E54-BF93-2B3C434C3EA8`, iOS 27.2. Each captured the shipped Home family selection → entry flow, held the same invitation, asserted changing artwork pixels, and recorded an actual 20-second simulator movie. The raw movies retain the current footer, navigation and text. No production file, project generation, QA simulator or soak simulator was changed in this round.

## Current-build recordings

The device was explicitly queried as **light appearance, Reduce Motion OFF** before capture. These artifacts are light-mode evidence; their names do not imply dark-mode verification.

| Family | Raw native movie | Duration | Bytes |
| --- | --- | ---: | ---: |
| Breath | [breath-20s.mov](/Users/bytedance/Desktop/正念/artifacts/material-motion-v2/breath-20s.mov) | 20.0017 s | 45,810,848 |
| Emotion | [emotion-20s.mov](/Users/bytedance/Desktop/正念/artifacts/material-motion-v2/emotion-20s.mov) | 20.0033 s | 35,958,165 |
| Feet | [feet-20s.mov](/Users/bytedance/Desktop/正念/artifacts/material-motion-v2/feet-20s.mov) | 20.0117 s | 45,505,041 |
| Hands | [hands-20s.mov](/Users/bytedance/Desktop/正念/artifacts/material-motion-v2/hands-20s.mov) | 20.0117 s | 42,635,039 |

`artifacts/material-motion-v2/` contains the four `.xcresult` bundles, complete test/build logs, 16 native XCTest screenshots and their manifests, untouched raw movies, and SHA-256 media provenance. No animation time or accessibility environment was injected. Captures use the real `PresenceField` Canvas/Metal implementation and `MotionTimeline`.

## Material-review derivatives

The original files remain unchanged. Labelled contact sheets are offline review derivatives extracted with AVFoundation:

- [Material detail at 1/10/19 s](/Users/bytedance/Desktop/正念/artifacts/material-motion-v2/material-detail-contact.jpg)
- [Full-screen breath/emotion, including footer](/Users/bytedance/Desktop/正念/artifacts/material-motion-v2/full-breath-emotion.jpg)
- [Full-screen feet/hands, including footer](/Users/bytedance/Desktop/正念/artifacts/material-motion-v2/full-feet-hands.jpg)
- Dense 1/3/5/…/19 s strips: [breath](/Users/bytedance/Desktop/正念/artifacts/material-motion-v2/breath-dense-contact.jpg), [emotion](/Users/bytedance/Desktop/正念/artifacts/material-motion-v2/emotion-dense-contact.jpg), [feet](/Users/bytedance/Desktop/正念/artifacts/material-motion-v2/feet-dense-contact.jpg), [hands](/Users/bytedance/Desktop/正念/artifacts/material-motion-v2/hands-dense-contact.jpg).

Full-resolution extracted frames are in each `{family}-frames/` directory, with actual presentation times in `analysis.json`. Representative contact sheets were visually inspected: the four silhouettes remain distinct; the feet field retains its low, broad construction, the hands field its paired volumes, and the emotion field changes its broad light boundary. These sampled images establish material shape at those moments, not a continuous-playback smoothness certification.

## Pixel and stable-content results

All four tests pass unchanged-anchor/support and absence-of-countdown/progress/completion checks over the actual dwell. Artwork comparisons use a native-element-derived crop below support text and above footer controls. For this layout each crop contains **1,353,156 pixels**. Navigation, clock, copy and footer controls are excluded from the numeric motion comparison, while remaining visible in the original movies.

| Family | First interval | Changed pixels | Second interval | Changed pixels |
| --- | ---: | ---: | ---: | ---: |
| Breath | 12.630 s | 1,054,932 | 16.969 s | 1,072,476 |
| Emotion | 12.582 s | 1,238,842 | 16.851 s | 1,334,821 |
| Feet | 12.813 s | 983,842 | 16.909 s | 983,534 |
| Hands | 12.610 s | 978,060 | 16.866 s | 1,014,901 |

These are lossless native screenshot comparisons, not differences between encoded video frames. `pixel-evidence.json` contains precise regions, image filenames and channel deltas; `MakeEvidence.py` reproduces the comparison and sparse contact sheets. Each test has zero failures/skips.

## Bounded cadence observations

The table measures **encoded simulator-display sample presentation times**, not app rendering FPS, GPU execution time, physical-phone smoothness or battery use. XCTest screenshot/AX work, screen recording and other host work can affect these intervals. The app requests at most 30 Hz for immersion, so a roughly 60 Hz recording must not be called 60 fps app rendering.

| Movie | Finite-PTS samples | Median interval | P95 interval | Largest interval | Intervals >100 ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| Breath | 1,149 | 16.67 ms | 20.00 ms | 140.00 ms | 4 |
| Emotion | 1,186 | 16.67 ms | 20.00 ms | 123.33 ms | 1 |
| Feet | 1,187 | 16.67 ms | 20.00 ms | 120.00 ms | 2 |
| Hands | 1,171 | 16.67 ms | 20.00 ms | 120.00 ms | 4 |

No encoded interval exceeded 250 ms in these captures. This does not identify the source of the shorter gaps or certify that the app never hitches. Two buffers per recording had nonfinite presentation timestamps; the offline parser counts and excludes those metadata values, preserving the valid timestamps in each `analysis.json`. It does not alter the movie or discard image pixels. No app/shader failure is inferred from those container timestamps.

The rare 120–140 ms recording gaps are a bounded reason to consider an Instruments trace that separates SwiftUI/app work from recording/host effects. No Time Profiler, Animation Hitches, long-stay or resource-growth probe was started during this capture task.

## Source and build identity

`source-before.json` and `source-after.json` inventory 33 source/config/test files. **The changed-file list is empty.** Only two capture methods were added to the pre-existing `UntimedMotionTests.swift` before that inventory, for feet and hands. No project regeneration was needed.

| Source/artifact | SHA-256 |
| --- | --- |
| PresenceField.swift | `658604c2f1d9df35ee009627cd9f17666cea375612fe34307f5b230a06d366b2` |
| PresenceLight.metal | `66c88f30abd60316df97fc132f8a011342e10d405381378efa78066de0c6b04f` |
| MotionDriver.swift | `5d545073cec4a732c5b0dd2e8a541740bdbc5e01dc071e3cb284777814bd1248` |
| PracticeView.swift | `0439273b14918b8a7192909c16d5ca93777779e21c18cec8b70ad85961f0db58` |
| RootView.swift | `4964ef38fcdbb849757d5e65a9c80fd3cfdafe3ac4bd9520fddd09949e7fc2b0` |
| UntimedMotionTests.swift | `612c27a77d12dde4ff937e53333c16c58b8768b228232cbf6193f2e03c81326d` |
| Built NowMindful.debug.dylib | `67862a59442e1e2b736f982ecda7ee7eb631ce4610bf458916c32796f0b12612` |
| Built default.metallib | `0a8b17ea2216fbdbb9365ff207b17c1d33bd47d835ce97e119ef267147f722ad` |

The full build inventory is `build-provenance.json`; movie hashes, sizes and durations are in `media-provenance.json`. Build directory: `build/LatestMotionDerivedData`.

## Reused lifecycle evidence and limits

The motion driver is byte-identical to the earlier V2 native freeze/real OS Reduce Motion proof in `docs/reports/untimed-motion-v2.md`. The current field still takes time from that gated driver, and the reaction clock retains the same activity/visibility/Reduce Motion checks. Material refinements did not introduce an independent clock. Freeze and OS settings flows were therefore not repeated in this round; the older exact-zero-pixel results remain explicitly prior-build evidence, while the four latest material movies/pixel tests are fresh current-build evidence.

This task did not test a new device, dark appearance, device energy/thermal performance, or a 60–90-minute foreground stay. Review0165 was released after capture, with the original light appearance and Reduce Motion OFF unchanged. No commit was made.
