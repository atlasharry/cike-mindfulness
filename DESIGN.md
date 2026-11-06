---
name: 此刻正念
description: 光的间隙；一句邀请，一个可以自然停留的原生空间。
colors:
  ground: "#F4F6F8"
  ground-dark: "#111A25"
  raised: "#FFFFFF"
  raised-dark: "#1C2937"
  ink: "#243345"
  ink-dark: "#E8EFF5"
  secondary: "#5C6C7D"
  secondary-dark: "#AABAC9"
  accent: "#345F91"
  accent-dark: "#A7C9EE"
  on-accent: "#FFFFFF"
  on-accent-dark: "#243345"
  membrane-pearl: "color(srgb 0.91 0.97 1)"
  membrane-ice: "color(srgb 0.68 0.87 0.94)"
  membrane-blue: "color(srgb 0.20 0.44 0.70)"
  membrane-deep: "color(srgb 0.10 0.23 0.40)"
  membrane-aqua: "color(srgb 0.29 0.68 0.73)"
  membrane-apricot: "color(srgb 0.92 0.68 0.48)"
rounded:
  family-selection: "15pt"
spacing:
  invitation-gap: "18pt"
  reading-gap: "10pt"
  content-inset: "28pt"
  section-gap: "24pt"
  control-gap: "10pt"
  footer-horizontal-gap: "16pt"
  footer-vertical-inset: "8pt"
components:
  button-primary-light:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.on-accent}"
  button-primary-dark:
    backgroundColor: "{colors.accent-dark}"
    textColor: "{colors.on-accent-dark}"
  library-row-light:
    backgroundColor: "{colors.raised}"
    textColor: "{colors.ink}"
  library-row-dark:
    backgroundColor: "{colors.raised-dark}"
    textColor: "{colors.ink-dark}"
---

# Design System: 此刻正念
<!-- impeccable:design-schema 1 -->

## Overview

**Creative North Star: "光的间隙"**

The interface offers a place to notice, not a task to finish. Mineral-white or deep-blue surfaces hold a stable Chinese invitation while translucent petals or broad flowing light occupy the lower space. The artwork has its own depth; ordinary controls remain recognizably native and quiet.

This refresh merges the approved V2 direction with the frozen implementation snapshot dated **2026-11-07, Asia/Shanghai**. Scope includes App UI, its motion service and shader, the integrated WidgetKit/ActivityKit surfaces, and the original Receiving light icon assets and renderer. This is implementation documentation, not a blanket final visual approval. The system-surface report records three successful native cycles. Installed iPhone Simulator SpringBoard Default/Dark icon verification now passes (1 test, 0 failures); normal Home captures confirm both appearances and the system mask. Physical-phone icon appearance remains deferred.

**Key Characteristics:**
- Stable invitation, optional supporting guidance, immediate exit.
- One adaptive interaction tint; richer color belongs to artwork.
- Two original motion families within one continuous spatial-light identity.
- Native navigation, sheets, menus, lists, forms and control feedback.
- Semantic typography and a text-first accessibility layout.

Extraction base: Git HEAD `271e7af55d6c2cf6554913bbec63db22363734ba`, with current working-tree source included; HEAD alone does not identify this snapshot. Exact file hashes and extraction time are in `.impeccable/design.json`. Source line references describe this extraction snapshot and can drift after edits. The earlier build2 PracticeView snapshot was `e0385b1744bbcdb93695f4aded8f5476c552840bae33db168951e98a68c7c142`. The final two-branch update is committed at `10f9a890dc6d20516fb55d545da4de5d49ad83c4`, candidate **1.0.0 (3)**: RootView SHA-256 `5f8eed08c708d9f5709e11d7ae102128f3d9720d7bfef8ef02089d369b105252`; PracticeView `0f2ba1ac3a861d8fa1285bc66ec5c2311fdc7cd83d2cc6f1c3cd1b4f87bb3762`. Other recorded production source hashes are unchanged. Original extraction and subsequent evidence checkpoints remain distinct in the sidecar.

## Colors

### Primary

`accent` / `accent-dark` are the adaptive cobalt / pale-blue interaction pair from `App/Assets.xcassets/AccentColor.colorset/Contents.json`. Root tabs, sheets and full-screen covers explicitly apply the dynamic asset. `on-accent` / `on-accent-dark` come from `PaperPalette.onAccent` for the primary button label. The native style controls pressed/disabled treatment; the component entries above record color roles rather than a custom background renderer. Sources: `App/UI/Theme.swift:7–15`; `App/UI/RootView.swift:18–47`.

### Neutral

`ground` is the page field, `raised` the library row surface, `ink` primary text and `secondary` supporting text. Each pair follows ColorScheme; presented content also receives the in-app preferred appearance. These are actual values, not a claim that every text/material composite has passed contrast review. Sources: `App/UI/Theme.swift:7–12`; `App/UI/LibraryView.swift:98`.

### System surfaces

Accessory widgets inherit native host ink and a clear widget container. The Live Activity lock card uses `.primary` / `.secondary`, `.activitySystemActionForegroundColor(.primary)` and `.activityBackgroundTint(nil)`, without an app-added reduced-luminance opacity. The Dynamic Island retains its native dark surface: white main text, white at 0.8 opacity for support, and a local presence-symbol color `Color(red: 0.655, green: 0.788, blue: 0.933)`. These are host-specific roles, not new global App palette primitives. Source: `Widgets/NowMindfulWidgets.swift:48–85,92–163`.

The Receiving light icon uses its own authored blue/aqueous gradients from `scripts/render-icon.swift:32–44`; those local material stops are not new UI accents. The regular icon ground uses the established `ground` token; the actual dark-slot PNG has a transparent surrounding area. The opaque deep-blue dark proof is not the catalog input.

### Artwork

The six `membrane-*` values preserve normalized sRGB components rather than rounding them into the earlier seed's hex colors. They are translucent material inputs, not six extra UI accents. Pearl/ice form grazing light, blue/deep form body and contact shade, aqua carries transmission, and apricot supplies limited warmth. Source: `App/UI/PresenceField.swift:178–183`.

The Metal flow field has its own light/dark float3 palette and premultiplied-alpha output. Those shader operands are renderer metadata in the sidecar, not flat UI swatches. The unused compatibility `clay` property is not normative; `moss` is only an alias for the current accent. Sources: `App/Shaders/PresenceLight.metal:22–26,113–119`; `App/UI/Theme.swift:13–15`.

**The Quiet Reading Zone Rule.** The animated field stays behind a fixed mask and ground-colored reading veil; it does not animate the contrast beneath the invitation. Hiding text removes its additional veil deliberately. Sources: `App/UI/PresenceField.swift:52–66`; `App/UI/PracticeView.swift:61–68`.

## Typography

Use SwiftUI system semantic styles with locale-appropriate Chinese glyph fallback. No bundled brand font, explicit family name, fixed font-size scale or numerical font-weight scale is established. Typography therefore lives here and in native sidecar metadata, not fabricated web-font declarations.

| Role | Actual SwiftUI style | Additional leading / source |
| --- | --- | --- |
| Invitation anchor | `.title2.weight(.regular)` | `.lineSpacing(7)`; `Theme.swift:71–75` |
| Invitation support | `.body` | `.lineSpacing(6)`; `Theme.swift:76–80` |
| Onboarding statement | `.title.weight(.regular)` | `.lineSpacing(7)`; `RootView.swift:209–213` |
| Primary action | `.headline` | No custom leading; `Theme.swift:33–40` |
| Reading heading/body | `.headline` / `.body` | Body `.lineSpacing(6)`; `Theme.swift:53–57` |
| Library title/subtitle | `.body.weight(.medium)` / `.subheadline` | Subtitle `.lineSpacing(3)`; `LibraryView.swift:82–86` |
| Family label / secondary controls | `.caption` / `.subheadline` | `RootView.swift:138–143,179–181` |
| Practice footer | Guidance `.subheadline`; exit `.body.weight(.medium)` | `PracticeView.swift:147–164` |

All abbreviated paths above are under `App/UI`. Line-spacing values are additional **SwiftUI points**, not absolute line heights or CSS multipliers. Invitations wrap naturally, fix vertical size and align leading. Library/settings rely on native navigation-title behavior; home/practice/details explicitly use inline titles. Numbered instructions remain appropriate in the system-widget setup guide; practice counters remain prohibited. Source: `App/UI/GuidesView.swift:104–117`.

## Layout

Frontmatter spacing names describe repeated observed roles; implementation currently uses local literals, not a central spacing enum. Do not infer an exhaustive 4/8-point scale or web breakpoints.

- Home, onboarding, practice and practice guidance use **28pt** horizontal insets and **620pt** maximum readable width. Home has **12pt** top / **24pt** bottom padding. Sources: `App/UI/RootView.swift:103–108,222–225`; `App/UI/PracticeView.swift:45–50,247`.
- Home's lock-screen entry has **44pt** minimum height. Invitation-to-action gap is **24pt**. Family selection is a normal HStack with **2pt** spacing; accessibility sizes use an adaptive grid with **136pt** minimum columns and **8pt** gaps. Sources: `App/UI/RootView.swift:95–101,132–164`.
- Practice top padding is **42pt**, changing to **24pt** at accessibility sizes. Its **180pt** minimum spacer reduces to **16pt**. Source: `App/UI/PracticeView.swift:43–47`.
- Practice footer uses `safeAreaInset` and `ViewThatFits(in: .horizontal)`: a **16pt**-spaced HStack with intrinsic-width labels is tried first, then a **4pt**-spaced VStack if it does not fit. The fallback is width-driven, not a forced accessibility-size branch. Text is not shrunk. Padding remains **28pt** horizontal / **8pt** vertical; both actions explicitly provide at least **44 × 44pt**. Sources: `App/UI/PracticeView.swift:117–164`.
- Home omits the decorative field at accessibility sizes. Practice omits it at accessibility sizes **while text is visible**; deliberately hiding text reveals the existing field, subject to all existing motion permissions. Restoring text restores the same cue and removes the field again. This preserves the user’s freeze choice, not a claim that a removed artwork view retains its internal phase. ScrollView keeps expanding text and controls reachable; do not shrink text to preserve art. Sources: `App/UI/RootView.swift:111`; `App/UI/PracticeView.swift:31–41,58–67`.
- At Home standard **XXL/XXXL only** (`.xxLarge` / `.xxxLarge`), an opaque ground follows InvitationText’s intrinsic height and scrolls with it; it extends across the reading width and fades **32pt** below. There is no measured-height state or new fixed text box. Standard Large is unchanged. Source: `App/UI/RootView.swift:62–64,75–91`.
- Library uses inset-grouped List; settings uses Form. Library rows have **10pt** vertical padding and **60pt** minimum content-frame height. Native list insets are not custom tokens. Sources: `App/UI/LibraryView.swift:72,95`; `App/UI/SettingsView.swift:10`.

Artwork scale follows the available view, not a fixed illustration box. Invitation center is `(0.67w, 0.76h)` or `(0.67w, 0.62h)` for feet; immersion center is `(0.57w, 0.69h)`. Width/height bounds and intentionally departing edges belong to the renderer, not a breakpoint system. Source: `App/UI/PresenceField.swift:112–136`.

## Elevation & Depth

Ordinary content uses tonal surfaces and native chrome; there is no app-wide custom drop-shadow vocabulary. iOS owns list, sheet and toolbar materials. Do not invent their radius, blur or shadow constants from screenshots.

Artwork depth is explicit: Canvas sorts curved membranes by depth and combines transmitted body, clipped reflection, near lip, rim and contact shade. One shared contact layer blurs at `layout.scale × 0.012` and translates by `(layout.scale × 0.004, layout.scale × 0.009)`. This is art rendering, not a reusable card shadow. Source: `App/UI/PresenceField.swift:185–198,307–374`.

The flow shader uses broad fronts, curtains or coexisting volumes; output alpha is bounded at `0.82`. Fixed masks and ground-colored veils protect text. The standard art footer keeps its existing ground fade. Only at accessibility text sizes, its actual control region has opaque `palette.ground` so reading cannot show through; the existing gradient extends **20pt** above it as a short transition. It is not a new raised panel. Sources: `App/Shaders/PresenceLight.metal:113–119`; `App/UI/PracticeView.swift:133–143`.

## Shapes

Bordered primary/secondary actions use the system **capsule** shape; geometry follows iOS and control size, not a hard-coded radius. Home family selections explicitly use continuous rounded rectangles with **15pt** corner radius and accent fill opacity **0.08** light / **0.13** dark. Sources: `App/UI/Theme.swift:42–44`; `App/UI/RootView.swift:186–188`.

The signature forms are asymmetric curved membranes for hands, feet and breath, and broad flow for sound, sight and emotion. These are generated geometry, not imported assets or botanical icons. Membranes vary in depth, curl, projected width and orientation. Sound uses wide fronts; sight a curtain; emotion coexisting volumes rather than purification or achievement. Sources: `App/UI/PresenceField.swift:99–109,155–176`; `App/Shaders/PresenceLight.metal:39–110`.

## Components

### Native actions and navigation

`PrimaryButton` is `.borderedProminent`, `.large`, `.capsule`, with a headline label. Its internal HStack has **10pt** spacing, **8pt** extra horizontal padding and **32pt** minimum content height before system styling. **32pt is not the final hit-target height.** A trailing SF Symbol exists only when supplied; there is no universal full-width action bar. Source: `App/UI/Theme.swift:26–44`.

TabView retains 此刻 / 练习 / 设置 in NavigationStacks. Practice/onboarding use ordinary `fullScreenCover`; details use native sheets. **There is no custom zoom transition.** Practice top controls are close, bookmark and more. Its footer has two plain-text actions, 多一点引导 and 到这里就好; exit dismisses immediately without a completion stage. Sources: `App/UI/RootView.swift:7–49`; `App/UI/PracticeView.swift:75–110,117–204`.

### Invitation and guidance

`InvitationText` places anchor/support **18pt** apart; `ReadingBlock` uses **10pt**. Optional guidance is a native scrollable sheet with unnumbered paragraphs, a bordered capsule to close guidance and a source link. Text stays stable until deliberately hidden; no timer advances it. Sources: `App/UI/Theme.swift:48–84`; `App/UI/PracticeView.swift:222–251`; `App/State/PracticeSession.swift:4–24`.

### Selection, library and settings

Family buttons use SF Symbols and captions, **7pt** internal gap, **10pt** vertical padding and **62pt** minimum frame height. Selected tint/fill and accessibility traits expose state. Library groups by family, with text and optional bookmark, **not artwork thumbnails**. Menu and a bordered capsule Toggle provide filtering; ContentUnavailableView handles empty content. Settings use native Picker, Toggle and destructive confirmation dialogs. Sources: `App/UI/RootView.swift:173–193`; `App/UI/LibraryView.swift:19–102`; `App/UI/SettingsView.swift:10–55`.

The companion sheet separates manual widget setup and user-started Live Activity. Busy/unsupported states disable starting; service state controls status. Its end clock-time communicates the administrative boundary, not practice progress. The system surfaces below render their own real stored invitation rather than assuming it equals the current Home selection. Sources: `App/UI/GuidesView.swift:3–89`; `Widgets/NowMindfulWidgets.swift:94,111,133,152`.

### PresenceField and motion

PresenceField combines a Metal `colorEffect` with Canvas for membrane families. It is decorative, does not accept touches and is hidden from VoiceOver. The deliberate light response is triggered by **showing/hiding text**, not tapping or dragging art. Sources: `App/UI/PresenceField.swift:25–85`; `App/UI/PracticeView.swift:206–213`.

| Transition | Actual implementation |
| --- | --- |
| Home family selection | Opacity inside `.easeInOut(duration: 0.26)`; no animation for Reduce Motion |
| Practice bookmark | Non-repeating symbol replacement with `.easeInOut(duration: 0.18)`; identity for Reduce Motion |
| Library favorites filter | `.easeInOut(duration: 0.2)` and symbol replacement; disabled/identity for Reduce Motion |
| Practice text visibility | `.easeOut(duration: 0.2)` opacity; no animation for Reduce Motion |
| Text/light response | Single **3.8s** response, `sin²(πx) × exp(−1.3x)`; no looping pulse |
| Artwork scheduling | Minimum interval **1/20s** invitation, **1/30s** otherwise; miniature presentation is static |

Sources: `App/UI/RootView.swift:177`; `App/UI/PracticeView.swift:83–84,208`; `App/UI/LibraryView.swift:35,76`; `App/UI/PresenceField.swift:27–28,90–97`. Scheduling values are **not measured FPS**. MotionTimeline samples accumulated monotonic uptime and pauses for invisibility, inactive scene, motion-off or Reduce Motion. Home additionally stops behind presentations/on another tab; practice stops behind detail sheets or while leaving. Restoring motion continues accumulated phase without a task-resume prompt. Sources: `App/Services/MotionDriver.swift:4–53`; `App/UI/RootView.swift:65–67`; `App/UI/PracticeView.swift:22–24`.

The final two-branch case M in [the small-layout report](docs/reports/small-layout-v2.md) passed on SE3 build3. Home’s actual near-glyph contrast measures **4.975:1 light / 8.826:1 dark**, without moved or shrunken text. In the AX hidden-art ROI, two frames differ by **51,916 pixels** when motion is permitted and **0** under global-off, manual freeze (also after text restore/hide), or actual system Reduce Motion. The static scenes still contain artwork. These are local contrast and motion-gate observations, not all-phase contrast certification, FPS or energy measurements. No art geometry, shader or clock was changed. Default-size long-stay/performance evidence in [the performance report](docs/reports/performance-v2.md) remains **Release 1.0.0 (2)** evidence; it is not relabeled as a build3 rerun or physical-phone performance.

The motion menu respects higher-level restrictions. With Reduce Motion enabled it displays the disabled reason 系统已开启减少动态效果; with app motion disabled it displays 光影流动已在设置中关闭. Only when both allow motion does it expose the local pause/resume action. This avoids offering an ineffective resume command. Source: `App/UI/PracticeView.swift:176–187`.

### Glanceable system surfaces

The accessory widget supports rectangular and inline families, with a meaningful practice-family SF Symbol. Rectangular layout uses a **4pt** VStack gap, medium caption identity and a medium headline invitation limited to two lines. Inline uses the system Label layout. Neither imports the animated artwork or forces an App-colored backing. Sources: `Widgets/NowMindfulWidgets.swift:48–85`.

Companionship uses `circle.lefthalf.filled`, matching the 此刻 tab. The lock card has **16pt** padding, a **14pt** main HStack gap, a **32pt** symbol frame and **5pt** text-stack gap. Dynamic Island compact/minimal regions use the same presence symbol; expanded content has an **8pt** stack gap. CompanionFooter uses ViewThatFits with an **8pt** horizontal arrangement and **4pt** stacked fallback; the end clock-time uses `.time`, never a countdown. Native hosts own final container geometry and material. Sources: `Widgets/NowMindfulWidgets.swift:98–199`.

[The system-surface report](docs/reports/system-design-v2.md) records three passed native request/recover/end runs: light, visually confirmed dark, and AXXXL dark after a test-only scrolling correction. Two earlier large-type harness failures remain recorded, not relabeled as passes. Observed black backing/white primary ink is a host result, not a universal material-color token. Always On hardware appearance, a newly forced minimal island and newly placed inline widget are not implied by these passes.

### App icon: 接住光 / Receiving light

The integrated mark is original geometry: two unequal cupped faces with an open receiving interval and a broad turned lip. `scripts/render-icon.swift` is the canonical geometry/color source; it generates PNG and SVG from the same three face arrays. `docs/design/app-icon-light.svg` and `app-icon-dark.svg` are generated inspection snapshots, not separate editable masters. Source: `scripts/render-icon.swift:6–9,32–87`.

The production catalog has two **1024 × 1024** entries: opaque RGB `AppIcon.png`, and RGBA `AppIconDark.png` with transparent surrounding area under `appearances: [{appearance: luminosity, value: dark}]`. Core paths remain consistent across appearances; only material colors change. There is **no custom tinted slot** and no authored rounded-square mask; iOS supplies icon masking and dark background treatment. `--opaque` dark exports are review composites only. Sources: `App/Assets.xcassets/AppIcon.appiconset/Contents.json`; `scripts/render-icon.swift:11–19,47–73`.

[Icon format notes](artifacts/icon-v2/selected/README.md) retain the Apple documentation links, installed Xcode template evidence and isolated actool/assetutil checks. [The integrated icon report](docs/reports/icon-v2.md) records the selected direction, format checks and **passed actual SpringBoard Default/Dark verification: 1 test, 0 failures** in `artifacts/icon-v2/native/selected-appearances-v2.xcresult`. The normal Home captures [Default](artifacts/icon-v2/native/screenshots/11-light-normal-home.png) and [Dark](artifacts/icon-v2/native/screenshots/13-dark-normal-home.png), inspected in this closure, show the integrated mark under the system mask after customization was dismissed; the [comparison](artifacts/icon-v2/native/native-icon-comparison.png) contains their actual icon crops. The report records installed/build Assets.car equality and restoration to Default appearance. The earlier observer failure remains recorded. This closes simulator icon integration evidence, not physical-phone or custom tinted/clear appearance. This documentation pass did not build, install or operate a simulator.

**The No Task Clock Rule.** Motion time exists only for decorative rendering. Practice has no countdown, sequence advancement, completion state or completion animation; guidance and scene changes do not advance it. Source: `App/State/PracticeSession.swift:4–24`.

## Do's and Don'ts

### Do:
- **Do** keep Chinese invitation text stable, naturally wrapped and semantically scaled.
- **Do** use the adaptive accent asset for native controls and PaperPalette for page surfaces.
- **Do** preserve ordinary native full-screen presentation, sheets, menus, lists and forms.
- **Do** let larger text displace decorative artwork and keep exits immediately available.
- **Do** distinguish rendering implementation from visual approval and measured device performance.
- **Do** retain source limitations in reading surfaces without presenting original prompts as book quotations.

### Don't:
- **Don't** restore cream/green seed tokens, universal full-width action bars or isolated hero illustrations.
- **Don't** add countdowns, progress, step counters, hidden automatic finishing or celebratory exits.
- **Don't** make breathing follow art, require gestures or repeat the text/light response as a pulse.
- **Don't** invent CSS fonts, fixed native control corners, unimplemented palette ramps or web hover states.
- **Don't** promote icon gradient stops or system-host appearance samples into global App UI tokens.
- **Don't** claim static source extraction proves smooth animation, contrast compliance or final aesthetic acceptance.
