# SpringBoard-only eight-hour soak observer

Prepared 2026-11-07 01:50; QA verified 01:52 Asia/Shanghai. The dedicated soak simulator `81825882-00A2-4735-AD69-4844784DF11D` has not been acted on by this investigation. No production source or main Xcode project changes.

## Proposed route

Use an isolated UI-test-only Xcode project, with no application target, no target dependencies, and a separate DerivedData directory. Build once; inspect its generated `.xctestrun`; execute `test-without-building` on an explicitly assigned QA simulator first. Only after root review should the same fixed observer run against the soak simulator.

Scratch project: `artifacts/soak-observer-probe/SoakObserverProbe.xcodeproj`.
Source: `artifacts/soak-observer-probe/ObserverTests/ObserverTests.swift`.

The only application proxy in the source is `XCUIApplication(bundleIdentifier: "com.apple.springboard")`. The test presses Home, waits for SpringBoard foreground, attaches its public accessibility tree with UTC timestamp, and captures `XCUIScreen.main.screenshot()`. Per root's probe request, it then uses a public top-left downward coordinate drag to reveal Notification Center, captures that tree and screenshot, and returns Home. It does not construct a mindfulness-app proxy, launch/activate/terminate any app, open URLs, call ActivityKit, dismiss the activity, change clock/timezone, or long-press/tap the island.

This can observe the compact surface from Home and the Notification Center lock-screen host. It does not prove expanded-island state or a physically locked device. Running XCTest installs/launches its own observer runner and briefly changes foreground UI before Home is pressed; it is not a zero-interaction passive probe.

## Verified build/configuration evidence

`xcodebuild ... -destination 'generic/platform=iOS Simulator' ... build-for-testing` returned `TEST BUILD SUCCEEDED`.

The **Xcode-generated** file is:

`artifacts/soak-observer-probe/DerivedData/Build/Products/SoakObserverProbe_iphonesimulator27.2-arm64-x86_64.xctestrun`

Its configuration contains:

- `UseUITargetAppProvidedByTests = true`.
- No `UITargetAppPath` or `UITargetAppBundleIdentifier`.
- `DependentProductPaths` contains only `SoakObserverTests-Runner.app` and its embedded test bundle.
- `TestHostBundleIdentifier = com.local.soakobserver.tests.xctrunner`.
- No NowMindful build product, bundle identifier, or dependency.

The extracted audit is `artifacts/soak-observer-probe/generated-config-audit.json`; build output is `artifacts/soak-observer-probe/build.log`. These are native generated settings, not invented/private switches.

## Actual QA execution

Root explicitly assigned preview simulator `0165D584-9827-4E54-BF93-2B3C434C3EA8` for one brief probe. The standalone `test-without-building` run completed at 2026-11-07 01:52:14 CST: **1 test passed, zero failures, 8.456 seconds**. `qa-test.log` ends in `TEST EXECUTE SUCCEEDED`. No activity was started. The simulator was released back to root immediately after evidence collection; no other device was acted on.

Results:

- `artifacts/soak-observer-probe/QAProbe.xcresult`.
- `artifacts/soak-observer-probe/QAProbe-attachments/91A584F9-5C5E-43A6-8377-388D89BDEF61.png`: visually inspected genuine Home screen.
- `artifacts/soak-observer-probe/QAProbe-attachments/1BD6601E-C8D9-4969-9A3A-A542C6792B23.png`: visually inspected genuine Notification Center/lock-screen host with clock and existing static 此刻正念 accessory. No Live Activity was expected on this QA device.
- Corresponding exported text attachments contain SpringBoard trees and UTC observation timestamps. `manifest.json` maps their original names.

Installation preservation evidence in `qa-before.json` and `qa-after.json`:

- NowMindful bundle path remained `.../Containers/Bundle/Application/4534085E-7DB4-4727-BF76-4CA22416C7AD/NowMindful.app`.
- Bundle inode `23107448`, creation time `1793986695.8529289`, and modification time `1793986695.986822` unchanged.
- Full bundle-tree SHA256 unchanged: `5ef61dc75e986534c34ef04528f299fea9b7cbbf5cffc386ad9e440b770e600e`.
- Data container remained `.../Containers/Data/Application/9C3C9235-C95D-427F-8C97-8FEE1A23223F`; inode `22789093`, creation time `1793966057.162534`, modification time `1793966057.164089` unchanged.
- Public `simctl spawn EXPLICIT_UDID launchctl list` snapshots contained no NowMindful/cikemindfulness process before or after. The test execution log contains only SpringBoard interaction; source and generated configuration contain no target-app lifecycle action/dependency.

Together these support that this observer did not reinstall or launch the target app in the QA run. Process snapshots alone are not a continuous lifecycle trace; the stronger safeguard is the source/configuration isolation. The test asserts Home foreground; its Notification Center identification is confirmed by visual inspection of the native capture, not by treating the optional clock lookup as an assertion.

## Execution after device assignment/review

Use an explicit UDID; never use the ambiguous `booted` alias. Keep the generated xctestrun unmodified and use this project's isolated products directory.

```sh
xcodebuild test-without-building \
  -xctestrun artifacts/soak-observer-probe/DerivedData/Build/Products/SoakObserverProbe_iphonesimulator27.2-arm64-x86_64.xctestrun \
  -destination 'platform=iOS Simulator,id=ASSIGNED_UDID' \
  -parallel-testing-enabled NO \
  -resultBundlePath artifacts/soak-observer-probe/UNIQUE_RUN.xcresult
```

Before a soak-device run, root should verify the generated configuration still excludes the target app and review the exact single test selected. Capture one observation shortly before the recorded expiry and another shortly afterward, retaining timestamps and screenshots. Do not infer expiration solely from a missing accessibility label: inspect the native screenshots and compare the island region. Any post-expiry app reconciliation should occur only after the independent system observation is captured.

## Alternatives and limitations

- `xcrun simctl io EXPLICIT_UDID screenshot PATH.png` is public, avoids any runner installation, and captures the current screen without app launch. Prefer this if the soak simulator is already showing a useful Home/island surface. `recordVideo` is also public and can bracket expiry; stop it with SIGINT to finalize the movie. Neither command navigates Home or provides an accessibility tree.
- Installed `simctl ui` help only exposes appearance, increase-contrast, and content-size controls. It offers no public tap/swipe/Home command. `simctl io` offers screenshot/video/display controls, not touch injection.
- Public unified logs can corroborate chronology but cannot establish which island layout was visible. Avoid private activity databases or undocumented accessibility automation.
- The local `xcodebuild.xctestrun(5)` manual documents `UseDestinationArtifacts` to skip installation of test artifacts. That alternative requires a preinstalled runner and a target-app bundle identifier, so it is unnecessary for the generated no-AUT configuration and is not the proposed first choice.

## Sources

- Local Apple tool documentation: `/Applications/Xcode.app/Contents/Developer/usr/share/man/man5/xcodebuild.xctestrun.5`; `xcodebuild -help`; `xcrun simctl help io`; `xcrun simctl help ui`.
- [Apple XCUIApplication bundle-identifier initializer](https://developer.apple.com/documentation/xcuiautomation/xcuiapplication/init%28bundleidentifier%3A%29): build lookup can install a matching app found in target dependencies, scheme build targets, or the root build-products directory. This is why complete build-product isolation matters.
