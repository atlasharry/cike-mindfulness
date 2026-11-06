# Native accessoryInline simulator verification

Scope: actual inline accessory placement through public iOS wallpaper UI on the QA iPhone 16 Pro simulator `17BB6E55-DB12-4182-BD8C-BD1E43A3AE08`, iOS 27.2. No production code, private preferences, injected widget host, physical-phone signing or global appearance changes.

`Tests/SystemSurfaceTests/InlineWidgetTests.swift` enters Notification Center using a public coordinate swipe, long-presses wallpaper, enters Customize → Lock Screen, opens the observed `inline-widget-reticle-view` date area, and selects the native provider cell `此刻正念, 此刻的邀请，顶部小组件`. It dismisses the picker, saves the wallpaper, leaves the switcher, and checks the real system-host identifier above the clock. It then taps that host into the actual practice and checks persistence after app termination.

## Evidence and selector discoveries

- Attempt 1: skipped, zero failures. The inline provider did render in the genuine picker, but the first selector expected a Button with Inline value. The observed native row is a CollectionView Cell. Full screenshot/tree attachments preserved under `artifacts/inline-widget/attempt1-attachments`.
- Attempt 2: skipped, zero failures. Selection and saving worked: native normal lock-screen screenshot `artifacts/inline-widget/attempt2-attachments/90C199AC-0521-4BE8-A526-0EDB7F05B1B7.png` visibly shows the invitation above the clock with no editor/gallery controls. Tree `AA6D31AA-5A4C-45FC-87C2-D4196FAC590D.txt` reports `com.local.cikemindfulness.widgets:MindfulInvitation` at `{30,77,342,36}`. This host is AX Other, whereas the rectangular host is AX Button; the test was corrected to query any native element with the exact identifier.
- Attempt 3: **passed**, 1 test, zero skips, zero failures in 53.545 seconds at 2026-11-06 20:38 CST. The normal host was identified above the clock; a public center tap opened the real practice (`session.close` appeared); the widget remained after app termination. Result bundle: `artifacts/inline-widget/attempt3.xcresult`; log: `artifacts/inline-widget/attempt3.log`.

## Final captures

- `artifacts/inline-widget/screenshots/inline-07-normal-lockscreen-after.png`: actual native inline host, editing dismissed.
- `artifacts/inline-widget/screenshots/inline-08-opened-practice.png`: practice opened by tapping that host.
- `artifacts/inline-widget/screenshots/inline-09-persists-app-terminated.png`: inline host after terminating app.
- Full native trees plus screenshots: `artifacts/inline-widget/attempt3-attachments/manifest.json`.

## Reproduction

```sh
xcodebuild test -project NowMindful.xcodeproj \
  -scheme NowMindfulSystemSurfaces \
  -destination 'platform=iOS Simulator,id=17BB6E55-DB12-4182-BD8C-BD1E43A3AE08' \
  -derivedDataPath build/InlineTestDerivedData \
  -resultBundlePath artifacts/inline-widget/attempt3.xcresult \
  -only-testing:SystemSurfaceTests/InlineWidgetTests/testPlaceActualInlineAccessoryAndOpenItsPractice \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO
```

This is genuine simulator Notification Center/lock-screen-host evidence. It does not certify hardware locking, Always On behavior, physical-device visibility, or per-unlock refresh. Widget timeline scheduling remains independently covered by core tests.
