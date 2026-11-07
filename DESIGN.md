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

The **2026-11-07, Asia/Shanghai** snapshot records the current motion implementation within the approved 光的间隙 direction. Scope includes App UI, its motion service and shader, the integrated WidgetKit/ActivityKit surfaces, and the original Receiving light icon assets and renderer. This is implementation documentation, not a blanket final visual approval. The system-surface report records three successful native cycles. Installed iPhone Simulator SpringBoard Default/Dark icon verification now passes (1 test, 0 failures); normal Home captures confirm both appearances and the system mask. Physical-phone icon appearance remains deferred.

**Key Characteristics:**
- Stable invitation, optional supporting guidance, immediate exit.
- One adaptive interaction tint; richer color belongs to artwork.
- Two original motion families within one continuous spatial-light identity.
- Native navigation, sheets, menus, lists, forms and control feedback.
- Semantic typography and a text-first accessibility layout.

Extraction base: Git HEAD `271e7af55d6c2cf6554913bbec63db22363734ba`, with current working-tree source included; HEAD alone does not identify this snapshot. Exact file hashes and extraction time are in `.impeccable/design.json`. Source line references describe this extraction snapshot and can drift after edits. The earlier build2 PracticeView snapshot was `e0385b1744bbcdb93695f4aded8f5476c552840bae33db168951e98a68c7c142`. The final two-branch update is committed at `10f9a890dc6d20516fb55d545da4de5d49ad83c4`, candidate **1.0.0 (3)**: RootView SHA-256 `5f8eed08c708d9f5709e11d7ae102128f3d9720d7bfef8ef02089d369b105252`; PracticeView `0f2ba1ac3a861d8fa1285bc66ec5c2311fdc7cd83d2cc6f1c3cd1b4f87bb3762`. These are historical build3 hashes. The sidecar records current source hashes for the motion revision and separately retains earlier checkpoints.

## Colors

### Primary

`accent` / `accent-dark` are the adaptive cobalt / pale-blue interaction pair from `App/Assets.xcassets/AccentColor.colorset/Contents.json`. Root tabs, sheets and full-screen covers explicitly apply the dynamic asset. `on-accent` / `on-accent-dark` come from `PaperPalette.onAccent` for the primary button label. `FastPressStyle` draws the accent capsule and sets opacity for pressed and disabled states. Sources: `App/UI/Theme.swift:7–15`; `App/UI/RootView.swift:18–47`.

### Neutral

`ground` is the page field, `raised` the library row surface, `ink` primary text and `secondary` supporting text. Each pair follows ColorScheme; presented content also receives the in-app preferred appearance. These are actual values, not a claim that every text/material composite has passed contrast review. Sources: `App/UI/Theme.swift:7–12`; `App/UI/LibraryView.swift:105`.

### System surfaces

Accessory widgets inherit native host ink and a clear widget container. The Live Activity lock card uses `.primary` / `.secondary`, `.activitySystemActionForegroundColor(.primary)` and `.activityBackgroundTint(nil)`, without an app-added reduced-luminance opacity. The Dynamic Island retains its native dark surface: white main text, white at 0.8 opacity for support, and a local presence-symbol color `Color(red: 0.655, green: 0.788, blue: 0.933)`. These are host-specific roles, not new global App palette primitives. Source: `Widgets/NowMindfulWidgets.swift:48–85,92–163`.

The Receiving light icon uses its own authored blue/aqueous gradients from `scripts/render-icon.swift:32–44`; those local material stops are not new UI accents. The regular icon ground uses the established `ground` token; the actual dark-slot PNG has a transparent surrounding area. The opaque deep-blue dark proof is not the catalog input.

### Artwork

The six `membrane-*` values preserve normalized sRGB components rather than rounding them into the earlier seed's hex colors. They are translucent material inputs, not six extra UI accents. Pearl/ice form grazing light, blue/deep form body and contact shade, aqua carries transmission, and apricot supplies limited warmth. Source: `App/UI/PresenceField.swift:223–228`.

The Metal flow field has its own light/dark float3 palette and premultiplied-alpha output. Those shader operands are renderer metadata in the sidecar, not flat UI swatches. The unused compatibility `clay` property is not normative; `moss` is only an alias for the current accent. Sources: `App/Shaders/PresenceLight.metal:24–28,121–127`; `App/UI/Theme.swift:13–15`.

**The Quiet Reading Zone Rule.** The animated field stays behind a fixed mask and ground-colored reading veil; it does not animate the contrast beneath the invitation. Hiding text removes its additional veil deliberately. Sources: `App/UI/PresenceField.swift:55–69`; `App/UI/PracticeView.swift:70–77`.

## Typography

Use SwiftUI system semantic styles with locale-appropriate Chinese glyph fallback. No bundled brand font, explicit family name, fixed font-size scale or numerical font-weight scale is established. Typography therefore lives here and in native sidecar metadata, not fabricated web-font declarations.

| Role | Actual SwiftUI style | Additional leading / source |
| --- | --- | --- |
| Invitation anchor | `.title2.weight(.regular)` | `.lineSpacing(7)`; `Theme.swift:107–111` |
| Invitation support | `.body` | `.lineSpacing(6)`; `Theme.swift:112–116` |
| Onboarding statement | `.title.weight(.regular)` | `.lineSpacing(7)`; `RootView.swift:321–325` |
| Primary action | `.headline` | No custom leading; `Theme.swift:33–40` |
| Reading heading/body | `.headline` / `.body` | Body `.lineSpacing(6)`; `Theme.swift:89–93` |
| Library title/subtitle | `.body.weight(.medium)` / `.subheadline` | Subtitle `.lineSpacing(3)`; `LibraryView.swift:87–91` |
| Family label / secondary controls | `.caption` / `.subheadline` | `RootView.swift:136–141,179–182` |
| Practice footer | Guidance `.subheadline`; exit `.body.weight(.medium)` | `PracticeView.swift:166–185` |

All abbreviated paths above are under `App/UI`. Line-spacing values are additional **SwiftUI points**, not absolute line heights or CSS multipliers. Invitations wrap naturally, fix vertical size and align leading. Library/settings rely on native navigation-title behavior; home/practice/details explicitly use inline titles. Numbered instructions remain appropriate in the system-widget setup guide; practice counters remain prohibited. Source: `App/UI/GuidesView.swift:104–117`.

## Layout

Frontmatter spacing names describe repeated observed roles; implementation currently uses local literals, not a central spacing enum. Do not infer an exhaustive 4/8-point scale or web breakpoints.

- Home, onboarding, practice and practice guidance use **28pt** horizontal insets and **620pt** maximum readable width. Home has **12pt** top / **24pt** bottom padding. Sources: `App/UI/RootView.swift:102–107,334–337`; `App/UI/PracticeView.swift:53–58,275`.
- Home's lock-screen entry has **44pt** minimum height. Invitation-to-action gap is **24pt**. Family selection is a normal HStack with **2pt** spacing; accessibility sizes use an adaptive grid with **136pt** minimum columns and **8pt** gaps. Sources: `App/UI/RootView.swift:94–100,130–162`.
- Practice top padding is **42pt**, changing to **24pt** at accessibility sizes. Its **180pt** minimum spacer reduces to **16pt**. Source: `App/UI/PracticeView.swift:51–55`.
- Practice footer uses `safeAreaInset` and `ViewThatFits(in: .horizontal)`: a **16pt**-spaced HStack with intrinsic-width labels is tried first, then a **4pt**-spaced VStack if it does not fit. The fallback is width-driven, not a forced accessibility-size branch. Text is not shrunk. Padding remains **28pt** horizontal / **8pt** vertical; both actions explicitly provide at least **44 × 44pt**. Sources: `App/UI/PracticeView.swift:136–185`.
- Home omits the decorative field at accessibility sizes. Practice omits it at accessibility sizes **while text is visible**; deliberately hiding text reveals the existing field, subject to all existing motion permissions. Restoring text restores the same cue and removes the field again. This preserves the user’s freeze choice, not a claim that a removed artwork view retains its internal phase. ScrollView keeps expanding text and controls reachable; do not shrink text to preserve art. Sources: `App/UI/RootView.swift:110`; `App/UI/PracticeView.swift:38–49,66–76`.
- At Home standard **XXL/XXXL only** (`.xxLarge` / `.xxxLarge`), an opaque ground follows InvitationText’s intrinsic height and scrolls with it; it extends across the reading width and fades **32pt** below. There is no measured-height state or new fixed text box. Standard Large is unchanged. Source: `App/UI/RootView.swift:63–65,76–92`.
- Library uses inset-grouped List; settings uses Form. Library rows have **10pt** vertical padding and **60pt** minimum content-frame height. Native list insets are not custom tokens. Sources: `App/UI/LibraryView.swift:77,101`; `App/UI/SettingsView.swift:10`.

Artwork scale follows the available view, not a fixed illustration box. Invitation center is `(0.67w, 0.76h)` or `(0.67w, 0.62h)` for feet; immersion center is `(0.57w, 0.69h)`. Width/height bounds and intentionally departing edges belong to the renderer, not a breakpoint system. Source: `App/UI/PresenceField.swift:147–171`.

## Elevation & Depth

Ordinary content uses tonal surfaces and native chrome; there is no app-wide custom drop-shadow vocabulary. iOS owns list, sheet and toolbar materials. Do not invent their radius, blur or shadow constants from screenshots.

Artwork depth is explicit: Canvas sorts curved membranes by depth and combines transmitted body, clipped reflection, near lip, rim and contact shade. One shared contact layer blurs at `layout.scale × 0.012` and translates by `(layout.scale × 0.004, layout.scale × 0.009)`. This is art rendering, not a reusable card shadow. Source: `App/UI/PresenceField.swift:230–243,395–463`.

The flow shader uses broad fronts, curtains or coexisting volumes; output alpha is bounded at `0.82`. Fixed masks and ground-colored veils protect text. The standard art footer keeps its existing ground fade. Only at accessibility text sizes, its actual control region has opaque `palette.ground` so reading cannot show through; the existing gradient extends **20pt** above it as a short transition. It is not a new raised panel. Sources: `App/Shaders/PresenceLight.metal:121–127`; `App/UI/PracticeView.swift:152–162`.

## Shapes

Accent and tinted action styles use SwiftUI `Capsule()` geometry. Home family selections explicitly use continuous rounded rectangles with **15pt** corner radius and accent fill opacity **0.12** light / **0.18** dark. Sources: `App/UI/Theme.swift:42–80`; `App/UI/RootView.swift:187–194`.

The signature forms are asymmetric curved membranes for hands, feet and breath, and broad flow for sound, sight and emotion. These are generated geometry, not imported assets or botanical icons. Membranes vary in depth, curl, projected width and orientation. Sound uses wide fronts; sight a curtain; emotion coexisting volumes rather than purification or achievement. Sources: `App/UI/PresenceField.swift:134–144,200–221`; `App/Shaders/PresenceLight.metal:43–118`.

## Components

### Native actions and navigation

`PrimaryButton` uses a native Button with `FastPressStyle(surface: .accent)`. Its headline and optional SF Symbol use a 10pt gap. The label adds 8pt horizontal padding and a 32pt minimum content height, then the accent style adds 20pt horizontal and 14pt vertical padding with a 44pt minimum. A press changes opacity and, when permitted, scale over 120ms. The Button retains its native activation and accessibility semantics. `App/UI/Theme.swift:26–81`.

TabView retains 此刻 / 练习 / 设置 in NavigationStacks. Practice/onboarding use ordinary `fullScreenCover`; details use native sheets. **There is no custom zoom transition.** Practice top controls are close, bookmark and more. Its footer has two plain-text actions, 多一点引导 and 到这里就好; exit dismisses immediately without a completion stage. Sources: `App/UI/RootView.swift:7–49`; `App/UI/PracticeView.swift:84–125,136–227`.

### Invitation and guidance

`InvitationText` places anchor/support **18pt** apart; `ReadingBlock` uses **10pt**. Optional guidance is a native scrollable sheet with unnumbered paragraphs, a tinted capsule to close guidance and a source link. Text stays stable until deliberately hidden; no timer advances it. Sources: `App/UI/Theme.swift:84–120`; `App/UI/PracticeView.swift:250–279`; `App/State/PracticeSession.swift:4–24`.

### Selection, library and settings

Family buttons use SF Symbols and captions, **7pt** internal gap, **10pt** vertical padding and **62pt** minimum frame height. Selected tint/fill and accessibility traits expose state. Library groups by family, with text and optional bookmark, **not artwork thumbnails**. Menu and a bordered capsule Toggle provide filtering; ContentUnavailableView handles empty content. Settings use native Picker, Toggle and destructive confirmation dialogs. Sources: `App/UI/RootView.swift:172–199`; `App/UI/LibraryView.swift:19–111`; `App/UI/SettingsView.swift:10–61`.

The companion sheet separates manual widget setup and user-started Live Activity. Busy/unsupported states disable starting; service state controls status. Its end clock-time communicates the administrative boundary, not practice progress. The system surfaces below render their own real stored invitation rather than assuming it equals the current Home selection. Sources: `App/UI/GuidesView.swift:3–89`; `Widgets/NowMindfulWidgets.swift:94,111,133,152`.

### PresenceField and motion

The six families sustain visible changes in form or position. The reading layer stays still and the user decides how long to stay. The primary oscillators span 6.4–10 seconds. `PresenceRhythm` supplies the common breath sample to the visible geometry and its optional haptic callback. [Motion specification](docs/specs/motion-v4.md) · [Artwork implementation](docs/reports/motion-art-v4.md)

| Family | Visible movement |
| --- | --- |
| Breath | Each 8s cycle moves from closed to open and back. Radial length ranges from 0.72 to 1.10 of authored length. At the closed turn the face retains 0.96 of its authored width and gains 0.35 radians of tilt. The secondary fan and curl lag the radial motion between turns. Their lag reaches zero with zero velocity at each reversal. |
| Hands | Two opposing fans approach and separate over 7.2s. Their roots and main fan angles carry the excursion. A small secondary delay gives tilt and curl different timing across fingers. |
| Feet | A 6.4s rolling transfer travels through the rear faces to the low foreground bowl. Its attachment remains low while the surfaces rock in depth. |
| Sound | Broad near and far wavefronts travel laterally. The width and position of each crest and its bright edge change independently. |
| Sight | A curtain flows vertically while its light boundary folds sideways. The foreground face changes width and separates from the rear face. |
| Emotion | Three persistent volumes travel along different paths, change shape and overlap. Their edges show which face is nearer. |

During permitted appearance or resume, the material opens over **550ms** with a smoothstep curve and zero velocity at both ends. Hiding or restoring text triggers a single **1.0s** light response that peaks at **190ms**. Home requests a **30Hz** rendering schedule and immersion **60Hz**. Actual delivery depends on the host and these rates have not been measured on a phone. The field remains hidden from accessibility and touch hit testing. `App/UI/PresenceField.swift:25–130,175–196,307–356`.

| Interaction | Current implementation |
| --- | --- |
| Press | 120ms ease-out. Enabled pressed opacity is 0.78, disabled opacity 0.45. Reduce Motion suppresses spatial press scaling. |
| Home selection | The new invitation and Start destination update immediately. The selected control responds with a 400ms spring (bounce 0.14). |
| Home field handoff | The outgoing live field holds for 90ms. The incoming field and its ground then fade in together over 510ms with zero endpoint velocity. Home uses one field at rest and at most two during transition. A reversal reuses the current pair. A third selection retains the visually dominant field. Coverage, inactivity, Reduce Motion and global motion-off settle the current family directly. |
| Reading and library | Reading opacity uses 160ms ease-out. Library filter/reflow uses a 340ms spring (bounce 0.08). Practice bookmark uses a 240ms spring and a single 1.8× symbol replacement. Guidance uses an ordinary sheet with a 320ms presentation transaction. Closing dismisses immediately. |
| Entry | Ordinary `fullScreenCover` presents the practice, whose own field unfolds. No custom whole-screen zoom is applied. |

The monotonic clock accumulates time while motion is permitted. Visibility, active scene, Reduce Motion, global motion, per-visit freeze and covering detail sheets govern drawing. Removing and later recreating the AX artwork view can begin a new visual phase. [Interaction implementation](docs/reports/motion-v4-interactions.md) · [Runtime review](docs/reports/motion-v4-runtime.md)

**呼吸节奏触感** is independent of entry feedback. Both preferences default off. With breath feedback enabled and supported, the displayed breath sample can trigger a **3.2s** continuous Core Haptics curve at an adjacent opening/closing reversal. The open and close curves have distinct intensity envelopes. Playback requires visible breath artwork, completed wake, active scene and permitted movement. Closing, interruption or a closed gate stops it. Skipped boundaries are discarded. A simulator lifecycle probe observed alternating displayed-phase callbacks, starting 4.010s after activation. It observed zero callbacks during the 9.007s background interval. Hardware onset, strength and comfort require physical-device assessment. [Haptic implementation](docs/reports/motion-v4-haptics.md)

Release **1.0.0 (4)** supplied twelve 20s Home/practice clips. The sampled frames show recognizable form or position changes in all six families. The sound-to-breath samples had little visible artwork at the origin and +0.232s, with petals visible by +0.497s. The user approved the amplitude and requested softer movement. [Build4 QA](docs/reports/motion-v4-qa.md)

Release **1.0.0 (5)** at `4938984b13c9cbaf478c6fdd9badb25681d9fa83` passed the early native case (1/1), the final motion suite (4/4) and the exported-package smoke tests (3/3). In the sampled hands→feet and sound→breath handoffs, the outgoing form remains identifiable as the incoming shape appears and only one invitation is visible. The sampled closed breath poses retain wide curved faces, and the opening excursion remains clearly visible. Continuous turning feel still requires normal-speed playback judgment. The user's recorded approval covers the amplitude assessed before this refinement. [Build5 QA](docs/reports/motion-v5-qa.md) · [Independent frame review](docs/reports/motion-v4-perceptual-review.md) · [Package verification](docs/reports/motion-v5-package.md)

The historical build3 two-branch case M in [the small-layout report](docs/reports/small-layout-v2.md) passed on SE3 build3. Home’s actual near-glyph contrast measures **4.975:1 light / 8.826:1 dark**, without moved or shrunken text. In the AX hidden-art ROI, two frames differ by **51,916 pixels** when motion is permitted and **0** under global-off, manual freeze (also after text restore/hide), or actual system Reduce Motion. The static scenes still contain artwork. These are local contrast and motion-gate observations, not all-phase contrast certification, FPS or energy measurements. No art geometry, shader or clock was changed. Default-size long-stay/performance evidence in [the performance report](docs/reports/performance-v2.md) remains **Release 1.0.0 (2)** evidence; it is not relabeled as a build3 rerun or physical-phone performance.

The motion menu respects higher-level restrictions. With Reduce Motion enabled it displays the disabled reason 系统已开启减少动态效果; with app motion disabled it displays 光影流动已在设置中关闭. Only when both allow motion does it expose the local pause/resume action. This avoids offering an ineffective resume command. Source: `App/UI/PracticeView.swift:197–208`.

### Glanceable system surfaces

The accessory widget supports rectangular and inline families, with a meaningful practice-family SF Symbol. Rectangular layout uses a **4pt** VStack gap, medium caption identity and a medium headline invitation limited to two lines. Inline uses the system Label layout. Neither imports the animated artwork or forces an App-colored backing. Sources: `Widgets/NowMindfulWidgets.swift:48–85`.

Companionship uses `circle.lefthalf.filled`, matching the 此刻 tab. The lock card has **16pt** padding, a **14pt** main HStack gap, a **32pt** symbol frame and **5pt** text-stack gap. Dynamic Island compact/minimal regions use the same presence symbol; expanded content has an **8pt** stack gap. CompanionFooter uses ViewThatFits with an **8pt** horizontal arrangement and **4pt** stacked fallback; the end clock-time uses `.time`, never a countdown. Native hosts own final container geometry and material. Sources: `Widgets/NowMindfulWidgets.swift:98–199`.

[The system-surface report](docs/reports/system-design-v2.md) records three passed native request/recover/end runs: light, visually confirmed dark, and AXXXL dark after a test-only scrolling correction. Two earlier large-type harness failures remain recorded, not relabeled as passes. Observed black backing/white primary ink is a host result, not a universal material-color token. Always On hardware appearance, a newly forced minimal island and newly placed inline widget are not implied by these passes.

### App icon: 接住光 / Receiving light

The integrated mark is original geometry: two unequal cupped faces with an open receiving interval and a broad turned lip. `scripts/render-icon.swift` is the canonical geometry/color source; it generates PNG and SVG from the same three face arrays. `docs/design/app-icon-light.svg` and `app-icon-dark.svg` are generated inspection snapshots, not separate editable masters. Source: `scripts/render-icon.swift:6–9,32–87`.

The production catalog has two **1024 × 1024** entries: opaque RGB `AppIcon.png`, and RGBA `AppIconDark.png` with transparent surrounding area under `appearances: [{appearance: luminosity, value: dark}]`. Core paths remain consistent across appearances; only material colors change. There is **no custom tinted slot** and no authored rounded-square mask; iOS supplies icon masking and dark background treatment. `--opaque` dark exports are review composites only. Sources: `App/Assets.xcassets/AppIcon.appiconset/Contents.json`; `scripts/render-icon.swift:11–19,47–73`.

[Icon format notes](artifacts/icon-v2/selected/README.md) retain the Apple documentation links, installed Xcode template evidence and isolated actool/assetutil checks. [The integrated icon report](docs/reports/icon-v2.md) records the selected direction, format checks and **passed actual SpringBoard Default/Dark verification: 1 test, 0 failures** in `artifacts/icon-v2/native/selected-appearances-v2.xcresult`. The normal Home captures [Default](artifacts/icon-v2/native/screenshots/11-light-normal-home.png) and [Dark](artifacts/icon-v2/native/screenshots/13-dark-normal-home.png), inspected in this closure, show the integrated mark under the system mask after customization was dismissed; the [comparison](artifacts/icon-v2/native/native-icon-comparison.png) contains their actual icon crops. The report records installed/build Assets.car equality and restoration to Default appearance. The earlier observer failure remains recorded. This closes simulator icon integration evidence, not physical-phone or custom tinted/clear appearance. This documentation pass did not build, install or operate a simulator.

**The No Task Clock Rule.** The rendering clock controls the visual cycle and optional breath-phase feedback. The invitation remains stable and the user exits directly at any point. Source: `App/State/PracticeSession.swift:4–24`.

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
