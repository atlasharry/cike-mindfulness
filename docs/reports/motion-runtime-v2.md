# Native motion runtime investigation and reusable driver

Date: 2026-11-06. Device: dedicated QA iPhone 16 Pro simulator, iOS 27.2, `17BB6E55-DB12-4182-BD8C-BD1E43A3AE08`. Runtime work only: the painter geometry is unchanged from the original delivery. This report is motion/lifecycle evidence, not approval of the old visual design.

## Finding and causal limits

The saved frozen-run logs show `animated=true`, `reduceMotion=false`, `scenePhase != .active`, `runningSince=nil`, and `time=0`. The immediate reason for the still artwork was the scene-activity guard: the animation clock never started. A second diagnostic run recorded no scene activation change or UIKit did-become-active notification while the art was mounted. These logs are preserved in `artifacts/motion-runtime-v2/paused-debug-first-run.log` and `paused-debug-second-run.log`.

The first attempted outside-XCTest comparison was invalid: `simctl openurl` left the native “open in app” confirmation visible, correctly making the app inactive. It is not used as movement evidence.

After a simulator shutdown/reboot, both an ordinary cold launch and the same cold-deep-link XCTest produced UIKit activation followed by SwiftUI `inactive → active`. TimelineView then advanced at its requested interval. Removing the extra diagnostic observers still produced normal activation and moving native pixels. Therefore:

- A broken TimelineView schedule or Date callback has **not** been established.
- No UIKit/SwiftUI activity disagreement was observed in the fresh instrumented runs.
- The upstream reason the earlier simulator session never delivered/observed activation cannot be determined from the saved logs. Reboot restored it, but that is not proof of a specific OS defect.
- No production activity guard was bypassed and no CADisplayLink workaround was introduced.

The old timer/art mismatch was possible by construction: `PracticeSession.begin()` starts its task on appearance, whereas the art waits for an active scene. The old practice timer moving was not sufficient evidence that the scene itself was active. V2 removes that practice timer/progression; this investigation makes no change to PracticeSession or other UI/state files.

## Reusable API and lifecycle contract

`App/Services/MotionDriver.swift` contains:

```swift
MotionTimeline(animated: !isExplicitlyFrozen) { elapsed in
    // Canvas, a colorEffect shader, or another decorative renderer.
    // elapsed is TimeInterval / Double, measured in active seconds.
}
```

`MotionTimeline` schedules at up to 30 Hz and samples `MotionDriver`, a small monotonic-uptime accumulator. It no longer uses wall-clock Date for animation phase. It freezes while the view is absent, `animated == false`, the scene is inactive/background, or real OS Reduce Motion is enabled. It preserves phase and automatically resumes when those conditions permit it. A hidden view also stops scheduling its timeline.

The driver has **no dependency on PracticeSession**, no task-completion state, no user-facing clock, and no requirement for an explicit tap after background return. V2's requested automatic foreground resumption is supported directly. Only the old PracticeView adapter keeps `animated=false` until its legacy resume button is tapped; tests for that old adapter are identified separately below.

`MotionDriver.setRunning(_:at:)`, `MotionDriver.time(at:)`, and `isRunning` are also available for a future display-callback renderer. Production defaults sample `ProcessInfo.processInfo.systemUptime`. Explicit timestamps appear only in deterministic clock unit checks, never in the native UI or video evidence.

`ContourField(family:animated:)` remains unchanged as an API and delegates only its clock wrapper to MotionTimeline. Its painter was byte-compared against the earlier delivered capture source and is unchanged (painter-body SHA-256: `5f11b71496fa3dca852152ec0e27aaf0760d69df6b1bf486073b398531dea796`). Temporary OSLog/UIKit diagnostics have been removed.

## Native verification

Five focused XCTest cases passed across the recorded runs:

- `testNativeFlowMoves`: flowing artwork changes in the real app.
- `testNativeMotionLifecycle`: movement, explicit pause, resume, and legacy PracticeView background-return behavior.
- `testNativeSystemReduceMotion`: actual Settings → Accessibility → Motion → Reduce Motion ON freezes the artwork; turning the OS setting OFF restores movement after the old adapter is resumed. The QA simulator finishes with this setting OFF.
- `testNativeHomeAutomaticallyResumesAfterBackground`: the home artwork resumes automatically after foreground activation with no practice resume tap. This checks the v2-relevant driver contract.
- `testNativePetalVideoEvidence`: movement over nine real seconds plus a native simulator recording.

The pixel assertions exclude timers, progress bars, controls, and system chrome. Practice artwork ROI is `(210,390)-(1000,1200)` on the 1206×2622 QA display. Home ROI is `(210,650)-(1000,1320)`. They compare actual captured pixels, not model parameters or directly supplied animation timestamps.

| Check | Separation | Changed artwork pixels |
| --- | ---: | ---: |
| Petal motion | 4.092 s | 288,413 / 639,900 |
| Explicit pause | 2.081 s | **0 / 639,900** |
| Explicit resume | 2.811 s | 292,002 / 639,900 |
| Legacy practice adapter: background-return pause | 2.112 s | **0 / 639,900** |
| Legacy practice adapter: explicit resume after background | 2.790 s | 265,432 / 639,900 |
| Flow motion | 5.129 s | 367,874 / 639,900 |
| Real OS Reduce Motion ON | 4.138 s | **0 / 639,900** |
| OS Reduce Motion OFF, old adapter resumed | 3.121 s | 307,306 / 639,900 |
| Home automatic foreground resumption | 3.109 s | 94,257 / 529,300 |
| Native video test screenshots | 9.162 s | 304,835 / 639,900 |

The explicit Settings test initially exposed test-navigation issues: tapping the labelled parent switch did not toggle the actual trailing control, and a second tap immediately after app activation could precede the Settings transition. The final test hits the native trailing switch, waits for foreground/transition settling, and verifies the actual switch value before inspecting the app. Failed exploratory logs are retained; they are not represented as successful Reduce Motion checks.

The source-level clock checks pass for active elapsed time, repeated lifecycle notifications, frozen phase, and seamless resumption. iOS 17 simulator-target Swift typechecking also passes. No iOS 18-only APIs, network dependencies, or runtime assets were introduced.

## Evidence artifacts

All paths below are under `artifacts/motion-runtime-v2/`:

- `native-motion-driver.mov`: actual 7.5117-second simulator display recording (4,707,642 bytes), captured after the XCTest scene marker, with no system confirmation dialog.
- `video-frames/frame-0.5.png`, `frame-3.5.png`, `frame-6.5.png`: frames extracted with AVFoundation. The geometry visibly changes. Encoding can cause pixel noise, so lossless XCTest screenshot comparisons independently establish movement.
- `pixel-evidence.json`: exact metrics, source filenames, regions, and screenshot time separation.
- `compare_pixels.py`: reproducible pixel comparison.
- `native-lifecycle-attachments/`, `reduce-motion-attachments/`, `home-resume-attachments/`, `video-test-attachments/`: native PNGs with XCResult manifests.
- `NativeMotionRuntime.xcresult`: durable passing flow/lifecycle test bundle. Other successful cases retain their complete logs and exported attachments; Xcode automatically prunes older DerivedData test bundles.
- `durable-lifecycle-test.log`, `reduce-motion-settled-test.log`, `home-auto-resume-test.log`, `native-video-test.log`: successful execution records.
- `native-state-probe.log`, `original-observers.log`, `cold-home.log`: observed native activation and timeline behavior after reboot.

## Reproduction commands

Run from the repository root. The Settings/pixel tests are deliberately scoped to the dedicated QA iPhone 16 Pro and its existing baseline layout; the redesign should adapt their artwork regions and remove legacy practice-adapter assertions.

```bash
scripts/generate-project.sh
xcrun swiftc -target arm64-apple-macos14.0 \
  App/Services/MotionDriver.swift Tests/StateTests/MotionDriverChecks.swift \
  -o /tmp/motion-driver-checks
/tmp/motion-driver-checks

xcodebuild -project NowMindful.xcodeproj -scheme NowMindfulSystemSurfaces \
  -configuration Debug -sdk iphonesimulator \
  -destination 'platform=iOS Simulator,id=17BB6E55-DB12-4182-BD8C-BD1E43A3AE08' \
  -derivedDataPath build/MotionDebugDerivedData -parallel-testing-enabled NO \
  -only-testing:SystemSurfaceTests/MotionRuntimeTests \
  CODE_SIGNING_ALLOWED=NO test

python3 artifacts/motion-runtime-v2/compare_pixels.py
```

For recording, run `scripts/capture-simulator-motion.py` against a fresh log from `testNativePetalVideoEvidence`, with marker `runtime-video-start`; the recorder waits for the actual native scene before starting. The captured video is not a direct-time injection or ImageRenderer composition.

## Remaining limits

The previous simulator inactivity's upstream cause remains unproven. Physical-device behavior, sustained GPU/energy cost, and new Metal artwork performance have not been measured. Native movement and lifecycle guards are now verified on the stated simulator, and new screenshot assertions will fail visibly if a future run stays frozen. The v2 redesign still needs its own layout, accessibility, motion-quality, and performance checks using this runtime foundation.
