# Targeted visual review fixes

Applied one bounded batch to App/UI only, after reading current RootView, AppModel and presentation coordinator integration. No state, routing, persistence, session timing, artwork or navigation design changes.

- Accessibility Dynamic Type practice layout now starts with the full current instruction. Decorative artwork is omitted at accessibility sizes; elapsed/progress metadata follows the instruction. The fixed footer contains only pause/resume (or completion), using concise labels at accessibility sizes. The existing top close button still ends/saves the session. Text remains fully scaled, unlimited and scrollable. At an accessibility-size step change or completion, ScrollViewReader returns to the reading-start anchor without an animated scroll. Standard-size ordering, art and action labels remain intact.
- Accessibility-size home layout starts with invitation and the existing start button; secondary prose, practice metadata and a smaller decorative field follow. Standard-size order stays intact.
- Root tint now resolves `model.colorScheme ?? scheme` for the TabView, sheets and full-screen covers. Modal surfaces explicitly receive the appearance preference. This handles forced dark on light OS and forced light on dark OS.
- Library subtitles, guide text, reusable reading blocks, source metadata, record metadata and settings/history/source footers use the existing adaptive `PaperPalette.secondary`. This retains the paper/moss hierarchy while avoiding translucent system secondary text on warm backgrounds.
- Removed the home navigation-bar brand Text that created an inert glass pill.
- Existing control accessibility IDs remain stable. At accessibility sizes the duplicate bottom `session.end` is intentionally absent; `session.close` remains available.

## Verification

`swiftc -frontend -parse App/UI/*.swift` passed.

Full UI dependency typecheck against the iOS 27.2 simulator SDK, with minimum deployment iOS 17, passed with no diagnostics:

```sh
xcrun swiftc -typecheck -target arm64-apple-ios17.0-simulator \
  -sdk /Applications/Xcode.app/Contents/Developer/Platforms/iPhoneSimulator.platform/Developer/SDKs/iPhoneSimulator27.2.sdk \
  App/UI/*.swift App/State/*.swift App/Services/*.swift Shared/Core/*.swift Shared/Activity/*.swift
```

Root owns integrated rebuild, the changed-case simulator capture and final review. This report does not claim screenshot revalidation or physical-device verification.
