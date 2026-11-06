# Fresh source-package Release smoke plan

Prepared 2026-11-07. **Preparation only:** isolated Release runner built successfully; no smoke test, simulator operation, main-app build, package installation, or source-archive mutation was performed. Root owns the fresh source-package build and assignment of preview `0165D584-9827-4E54-BF93-2B3C434C3EA8` after its installed Release identity is recorded. QA17 long-stay and dedicated soak8182 were untouched.

## Candidate artifacts

- Project: `artifacts/package-rebuild/SmokeProbe/PackageSmokeProbe.xcodeproj`.
- Specification: `artifacts/package-rebuild/SmokeProbe/project.yml`.
- Source: `artifacts/package-rebuild/SmokeProbe/SmokeTests/PackageSmokeTests.swift`.
- Build log: `artifacts/package-rebuild/SmokeProbe/build.log` (`TEST BUILD SUCCEEDED`, Release, generic iOS Simulator).
- Source/config hashes: `artifacts/package-rebuild/SmokeProbe/probe-source-config-sha256.json`.
- Configuration audit: `artifacts/package-rebuild/SmokeProbe/generated-config-audit.json`.
- Ready opt-in run specification: `artifacts/package-rebuild/SmokeProbe/DerivedData/Build/Products/PackageSmokeProbe_iphonesimulator27.2-arm64-x86_64-opt-in.xctestrun`.

The source SHA-256 is `792fb0f8f420c563deae5c7dc370d28b3b503e37d2359e76686b34d9acf8b3ef`. This is a separate test bundle, not a change to production/runtime or main test targets.

## Why it preserves the installed Release app

The project has only a UI test target, no application target, no target dependency, no TEST_TARGET_NAME and no main-project references. Its independent `Release-iphonesimulator` products directory contains only `PackageSmokeTests-Runner.app` and `PackageSmokeTests.swiftmodule`.

Xcode generated `UseUITargetAppProvidedByTests=true`, no `UITargetAppPath`, and no `UITargetAppBundleIdentifier`. `DependentProductPaths` contains only the runner and its embedded `.xctest`. The sole app proxy explicitly uses `com.local.cikemindfulness`; with no matching build artifact in this isolated project/products location, it uses the already-installed app. Do not copy NowMindful.app into this products directory, add an AUT dependency, or execute the normal app test scheme for this package check.

The original generated xctestrun is preserved. The opt-in copy differs only by the documented test-host `EnvironmentVariables` entry `MINDFUL_PACKAGE_SMOKE_OPT_IN=1`. Without that variable, tests skip before any device orientation change or app launch. The runner is itself a Release build; the stronger protection is absence of any AUT product rather than the runner's optimization setting.

## Bounded coverage

1. `testAFirstLaunchOnboardingReachesHome`: resets only the dedicated `--ui-testing` preferences suite, actually taps onboarding's start action, verifies onboarding disappears and Home has nonempty anchor/support, and attaches both native screens.
2. `testBBreathStableMovingWindowFreezeResumeAndDirectExit`: selects breath from the ordinary Home family control, enters with Home's actual button, checks exact anchor/support transfer, observes an at-least-20-second foreground interval with two actual artwork pixel differences, then freezes for a fixed-region zero-change check, resumes for another nonzero-change check, and directly exits to the same Home cue.
3. `testCEmotionStableMovingWindowAndDirectExit`: equivalent ordinary Home entry and twenty-second moving/stable-cue window for the shader-dominant emotion family, then direct exit. It omits another freeze cycle.

Retired timed-control IDs must remain absent. The fixed artwork region is derived once per visit from native support/footer geometry; it excludes status text, anchor/support and controls. It must have more than 150 points of height. Motion requires over 1,000 changed RGBA channels across each pair; freeze requires exactly zero. Counts describe screenshot-channel changes, not rendered FPS, GPU load or energy. Failure must remain failure; do not lower these expectations to manufacture a pass.

All launches use `--ui-testing --reset-state`; ordinary user defaults are not deleted. The one-shot reset flag is removed immediately after launch. Each test terminates the app only if that test launched it. The probe does not enter the companion sheet, request/end a Live Activity, set permissions, open system Settings, change appearance/Reduce Motion, or use private APIs. Normal app foreground reconciliation still runs as part of launching the real app; root should assign a preview without an important existing companion.

## Root inspection and preconditions

Before execution, root should:

- Finish the independent fresh source-archive Release build and install that exact bundle on the assigned preview simulator. Record extracted source identity, build command, installed app path, executable/full-bundle hashes, bundle inode/creation time, data-container identity and `CFBundleShortVersionString/CFBundleVersion`. This is the app whose behavior the smoke run will test.
- Confirm the observer products remain isolated and recheck `generated-config-audit.json` against the actual opt-in `.xctestrun`. Confirm the only edit from Xcode's generated original is the opt-in environment entry.
- Confirm an iPhone16Pro-sized preview is available with standard Dynamic Type and real system Reduce Motion OFF. The test sets portrait, resets only the UI-test suite (global app motion therefore defaults on), and otherwise preserves system settings. If the motion/ROI preconditions fail, diagnose the precondition rather than claiming a renderer regression or changing device settings invisibly.
- Assign the preview explicitly. Never use `booted`, QA17, or soak8182 for this probe.

## Execution command after assignment

From the repository root, with a fresh result path:

```sh
xcodebuild test-without-building \
  -xctestrun artifacts/package-rebuild/SmokeProbe/DerivedData/Build/Products/PackageSmokeProbe_iphonesimulator27.2-arm64-x86_64-opt-in.xctestrun \
  -destination 'platform=iOS Simulator,id=0165D584-9827-4E54-BF93-2B3C434C3EA8' \
  -parallel-testing-enabled NO \
  -resultBundlePath artifacts/package-rebuild/SmokeProbe/PackageReleaseSmoke.xcresult
```

Use `-only-testing:PackageSmokeTests/PackageSmokeTests/TEST_METHOD` if running the family cases separately to simplify movie coordination. Do not use the main project/scheme with `test` here. Onboarding can run alone first; the family cases reset the isolated suite independently and do not depend on test order.

Afterward record the installed bundle identity/hash/path/inode again and compare it with the pre-run Release provenance. Ordinary launch may update app data, so data contents are not expected to be identical, but app-bundle identity must remain unchanged. Export XCTest attachments with public `xcresulttool export attachments`, retain test log and raw movies, and inspect the actual frames before making a visual acceptance claim.

## Public recording markers

Runner stdout emits flushed `PACKAGE_SMOKE_EVENT {JSON}` lines with family, UTC epoch and monotonic uptime. Relevant events:

- `recording-window-ready`: app is foreground on the requested practice; includes exact anchor/support and a three-second lead.
- `recording-window-start`: beginning of the measured stable interval.
- `recording-window-end`: at least twenty real seconds later; includes actual duration and both moving-pixel deltas.
- `freeze-check`, `resume-check`, `visit-complete`, `app-terminated`.

Root's host wrapper can start `xcrun simctl io EXPLICIT_UDID recordVideo --codec=h264 PATH.mov` on READY, retain the recorder's actual `Recording started` output, and send SIGINT after WINDOW-END. Preserve the full raw movie including lead/tail; START/END timestamps identify the intended twenty-second segment. If recorder startup misses the start marker, do not label it a full twenty-second capture without checking actual duration/frames. Use an explicitly labelled derivative if trimming for presentation. Screenshot sampling itself adds some overhead, so `actual_seconds` can exceed twenty; that is reported rather than disguised.

## Evidence boundary

Current evidence is **runner build/configuration inspection only**. The three candidate tests have not executed. A later pass will establish bounded behavior of the recorded installed source-package Release artifact, not replace the existing broader 11-test acceptance suite or certify performance, eight-hour expiry, physical-device behavior, or all accessibility modes.
