# V2 icon — selected, integrated and verified on SpringBoard

**01「接住光 / Receiving light」is integrated.** Actual iPhone Simulator SpringBoard captures confirm the selected mark, system-applied rounded mask, opaque regular icon and separate dark foreground on the system's dark ground. Both captures were taken after dismissing customization, and the preview device's original Default icon appearance was restored.

## Design decision

The parent reviewed three original code-native SVG concepts and native 60/32px proof boards, then selected 01. Its two unequal cupped faces form one open receiving space, connecting the application's petal and light materials. Concept 02 made the gap between two folds explicit but could read as paired punctuation; concept 03 preserved V1's attention arcs but was more generic. Exploration remains at `artifacts/icon-v2/`; no borrowed logo, SF Symbol or external bitmap was embedded.

The selected dark variant uses exactly the same three path geometries with lighter blue/aqueous transmission. No fourth concept or added ornament was introduced. The opaque `#111A25` dark composite is a review proof only; the catalog dark input has transparent surrounding pixels so the system can supply the ground, following [Apple's asset-catalog guidance](https://developer.apple.com/documentation/xcode/configuring-your-app-icon). Keeping the core mark unchanged also follows [Apple's icon appearance guidance](https://developer.apple.com/design/human-interface-guidelines/app-icons).

## Exact integrated files

| File | Role |
| --- | --- |
| `scripts/render-icon.swift` | 89-line original Swift/CoreGraphics geometry renderer; shared arrays generate PNG and SVG |
| `App/Assets.xcassets/AppIcon.appiconset/AppIcon.png` | 1024×1024 opaque RGB, pixel-identical to approved concept 01 |
| `App/Assets.xcassets/AppIcon.appiconset/AppIconDark.png` | 1024×1024 RGBA foreground; transparent corners, same geometry |
| `App/Assets.xcassets/AppIcon.appiconset/Contents.json` | Regular and `luminosity: dark` universal iOS entries; no tinted asset |
| `docs/design/app-icon-light.svg` | Generated self-contained light vector source snapshot |
| `docs/design/app-icon-dark.svg` | Generated self-contained dark foreground vector snapshot |

The renderer preserves the existing no-argument destination `App/Assets.xcassets/AppIcon.appiconset/AppIcon.png` and explicit output-path CLI. `--dark` defaults to `AppIconDark.png`; `--opaque` makes review composites; `--size=` renders small proofs directly; an `.svg` output path writes the same curve arrays as vector. Default behavior was tested in an isolated temporary cwd before integration.

The six files were copied only after the parent explicitly released the icon freeze. The artist did not regenerate the main project, modify UI/core/artwork sources or commit changes.

## Asset format and build verification

The precise dark appearance dictionary was read from Apple's installed Xcode template at `.../Project Templates/MultiPlatform/Application/iOS Foveated Streaming App.xctemplate/Assets.xcassets/AppIcon.appiconset/Contents.json`; a copy is retained under `artifacts/icon-v2/selected/apple-xcode-template-Contents.json`.

An isolated `actool` compile at minimum deployment 17.0 passed without warnings/errors. `assetutil` confirmed regular and `UIAppearanceDark` 1024 renditions. This establishes accepted catalog encoding; it does not assert iOS 17 supports the iOS 18+ Home Screen customization feature.

The integrated app build succeeded using `build/IconReviewDerivedData`, with log `artifacts/icon-v2/native/app-build.log`. The installed app's `Assets.car` SHA-256 exactly matches that build: `b7d44ab32eef23942041a7ad6111abc0ae8eb0b276796f8eebeefc06a3922727`. Production source hashes and bundle metadata are recorded in `artifacts/icon-v2/native/integration-evidence.json`.

## Actual native verification

Device: preview iPhone 16 Pro `0165D584-9827-4E54-BF93-2B3C434C3EA8`, iOS 27.2 / 24B8117. No QA17, SE634 or soak818 simulator was touched.

An isolated `artifacts/icon-v2/IconObserver` UI-test project used public XCTest SpringBoard controls. It navigated Home pages, long-pressed the actual app icon, opened Edit Home Screen → Customize, explicitly selected Default and Dark, and dismissed the sheet before recording each normal Home screen. The observer has no target-app launch, activation, termination, URL or practice-route call.

- **Control-discovery probe:** 1 test passed.
- **Final appearance verification:** 1 test passed, 0 failures. Result: `artifacts/icon-v2/native/selected-appearances-v2.xcresult`.
- The first appearance attempt failed in the observer because a hitability check during retained customization dismissal paged into App Library. Its context menu correctly lacked Edit Home Screen. The observer was corrected to establish a normal Home state and wait for hittable icons before paging. The product/icon was not changed; the failed log/result are preserved.
- The final run explicitly asserted the Default and Dark selections, then restored Default. It also asserted that the customization sheet and Home editing controls were absent in the normal captures.

Primary screenshots:

- `artifacts/icon-v2/native/screenshots/11-light-normal-home.png`
- `artifacts/icon-v2/native/screenshots/13-dark-normal-home.png`
- `artifacts/icon-v2/native/screenshots/14-restored-default-home.png`
- Selected-state controls and accessibility trees are alongside these files.
- `artifacts/icon-v2/native/native-icon-comparison.png` places the two **actual XCTest icon crops** side by side at their original 204×272 pixels. It adds labels only; it does not redraw the icon or simulate an iPhone mask. Full unmodified screen captures remain the primary evidence.

Visual inspection confirms the white regular ground and rounded mask; the dark icon uses the system's black gradient with the intended lighter foreground. The opening remains clear and no path is clipped by the OS mask. The blue new/update dot belongs to SpringBoard and is not part of the icon artwork.

The preview device was returned to its original Default icon appearance and released. Actual physical-phone appearance remains deferred; no custom tinted/clear rendition or hardware test is claimed.
