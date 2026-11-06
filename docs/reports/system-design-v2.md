# V2 system-surface design and code audit

The initial audit below was read-only. Root subsequently approved the bounded Widgets-only implementation; results are recorded at the end. The dedicated soak device `81825882-00A2-4735-AD69-4844784DF11D` was never contacted by this work. Its existing root-captured images were inspected only as local files. CompanionService, session policy, attributes and icon remained unchanged.

## Native platform verdict

Pass: these are genuine WidgetKit/ActivityKit surfaces with native sizing, native interaction and direct practice links. They do not need new UI frameworks, a widget feature expansion, animated artwork, a progress indicator or another scheduling mechanism. Their outstanding problems are visual consistency and actual rendered contrast.

Provisional **pre-patch** source/evidence-based health score, limited to these surfaces:

| Dimension | Score | Evidence/limit |
|---|---:|---|
| Accessibility | 2/4 | Short semantic text and useful AX labels; latest actual Live Activity card has low composited contrast. No fresh V2 large-type/AOD check. |
| Performance | 4/4 | Static lightweight widget/activity views; no continuous animation/render loop. This is source assessment, not hardware profiling. |
| Appearance/theming | 1/4 | Live Activity still owns old cream/green colors; green icon also predates approved V2. Actual host differs materially from code colors. |
| Platform conformance | 4/4 | Native hosts, native system presentations, short SF-symbol content and exact deep links. |
| Adaptivity | 2/4 | Two-line invitations work in observed normal hosts, but expanded footer and lock-card footer use nonwrapping HStacks; V2 AXXXL remains unobserved. |
| Total | **13/20** | Bounded repair, with targeted native confirmation required. |

## Evidence freshness

Current code inspected: `Widgets/NowMindfulWidgets.swift`, `App/UI/RootView.swift` presence entry, `App/UI/GuidesView.swift` companion state, original AppIcon and its generator. Current product/design authority: `DESIGN.md`, `docs/specs/v2-contracts.md`.

Native evidence inspected:

- **Latest available activity appearance:** `artifacts/soak-v2/checkpoints/20261107-013403-passive.png`. The actual lock-screen host still shows the foot invitation, absolute end time and app name. The card is yellowish glass with pale ink, rather than either palette pair written in Swift. The local filename supplied in the coordination message was approximate; the actual existing file above is the audit source.
- Start-of-soak card: `artifacts/soak-v2/start/attachments/4AE001FF-5CF7-457F-A9E3-1F4FFDED7005.png`; same appearance. The associated start JSON describes an eight-hour companion window, not a practice timer.
- Earlier actual expanded island: `artifacts/screenshots/round1/activity-03-island-long-press-result.png`. Black native island with legible light type and no countdown.
- Earlier actual rectangle: `artifacts/screenshots/round1/widget-09-installed-lockscreen.png`. Native monochrome; invitation readable, with a rather heavy two-line break.
- Earlier actual inline family: `artifacts/inline-widget/screenshots/inline-07-normal-lockscreen-after.png`, previously verified as a normal system host rather than editor/gallery.
- `App/Assets.xcassets/AppIcon.appiconset/AppIcon.png` is still the green open-ring mark.

Older captures establish incumbent appearance/function, not acceptance of a new V2 palette. The passive soak capture establishes current visibility/appearance only; this audit does not infer lifecycle completion or eight-hour success from it.

## Findings and concrete recommendations

### [P1] Actual lock-card text contrast is insufficient

**Location:** `Widgets/NowMindfulWidgets.swift:153–192`.

This is an observed problem, not merely disagreement with the theme. Pale invitation/body text sits on pale yellowish glass. Illustrative original-image samples in the latest passive capture are text `(239,238,227)` at `(400,2110)` and nearby card backing `(194,177,112)` at `(300,2070)`, approximately **1.83:1**. These point samples are not an exhaustive WCAG measurement, but they establish that code-only palette ratios cannot certify this capture.

The code's `colorScheme` branch and `activityBackgroundTint` cannot be assumed to map directly to those pixels. Do not attribute the result to a specific material/luminance bug without a targeted native comparison.

**Recommended bounded correction:** use the native default activity backing (`activityBackgroundTint(nil)`) with semantic primary/secondary foreground roles for text, retaining the mineral/cobalt identity only in the quiet symbol if the host permits it. This is a genuine overlapping system surface; native backing is consistent with DESIGN.md's materials policy. Remove whole-content `.opacity(isLuminanceReduced ? 0.85 : 1)` so the app does not further fade readable text when the system already owns luminance. Keep the static composition.

If an authored backing is required, the bounded alternative is to replace all four old values together with the exact V2 ground/ink pairs, keep text opaque, and accept it only after inspecting actual composited native captures. Nominal opaque ratios are 11.86:1 for light ink, 4.98:1 for light secondary, 15.10:1 for dark ink and 8.83:1 for dark secondary; these are **token ratios, not proof of host output**. Do not add an ad hoc translucent overlay or another colored glass layer to mask the issue.

### [P2] Old system-surface identity remains after the app's V2 redesign

**Location:** lock-card old RGB colors at `Widgets/NowMindfulWidgets.swift:153–160`; leaf symbols at `:98`, `:130`, `:138`, `:165`; root-owned icon generator `scripts/render-icon.swift`.

The leaf plus cream/green icon/backing preserves the rejected botanical world. It is a consistency issue, not a broken interaction.

**Bounded correction:** keep the simple static system layout. Replace the accompaniment leaf with the already-used presence symbol `circle.dotted`, subject to tiny-size inspection; maintain the existing `此刻正念陪伴` accessibility label. Keep meaningful family symbols in the static invitation widget. Do not import app artwork, petal shaders or new bitmap assets into the extension.

For the app icon, root may keep the authored open-ring geometry and recolor only: cobalt `#345F91` backing, mineral-white `#F4F6F8` outer ring, pale blue `#A7C9EE` inner ring and restrained apricot `#DBB286` point. This is a small root-owned asset task, not a request for a new logo system.

### [P2] Footer rows lack a large-type escape hatch

**Location:** expanded island `Widgets/NowMindfulWidgets.swift:114–125`; lock card `:179–184`.

The action phrase and absolute end time share horizontal rows. Their normal-size captures fit, but larger type/localized time formats have no deliberate wrapping strategy. This is a source-based adaptation risk; no clipping is claimed without a new capture.

**Bounded correction:** use `ViewThatFits(in: .horizontal)` with the present horizontal row and a leading-aligned stacked fallback, or one short wrapping Text for the lock-card footer. Preserve the end time as a clock value; do not turn it into remaining time. Use semantic caption/subheadline styles, never scale the Chinese text down to fit. Keep system-owned region spacing and margins.

### [P3] Invitation weight and action phrasing can better match the new entry grammar

**Location:** widget invitation `:76–79`, expanded invitation `:110–113`, lock-card invitation `:172–174`, tap labels/copy `:70`, `:83–84`, `:115`, `:182`.

The existing headline is concise but carries a bolder editorial emphasis than V2's regular/medium invitation. The three versions of “打开练习 / 轻点进入练习 / 轻点练习” also sound closer to the retired task-oriented UI than the app's `留在这里` entry.

**Bounded correction:** keep each widget's short invitation and two-line limit, use `.headline.weight(.medium)` where the system allows, and use one consistent action phrase such as `轻点，留在这里` in visible expanded/lock-card support and AX hints. Avoid redundant AX action text in both label and hint: label app + actual invitation; hint `轻点，留在这里`. Preserve native inline Label behavior and the system tint.

Keep stale copy `这一段陪伴已结束` / `随时回来坐一会儿`; it is calm and accurately distinguishes stale companionship from an unbounded practice.

### [P2, follow-up outside this patch] The app cannot currently read back the actual active invitation

`CompanionView` correctly hides `model.suggestion.invitation` while an activity is active. This avoids a false claim after the person changes Home family or a daily suggestion changes. The active Live Activity itself correctly uses `context.state.invitation` and `context.state.practiceID`, and its URL points to that actual stored practice.

The remaining UX gap is that the in-app active companion sheet says only that companionship continues; it does not show the actual invitation retained by ActivityKit. It would be incorrect to “fix” this by showing the current Home suggestion. A later, separately scoped read-only projection from the recovered activity's real content could support that UI. It requires a service API addition and is **not part of this visual patch**, especially while the soak is running. No CompanionService/session-policy/expiry changes are proposed now.

## Nonissues to preserve

- **Actual active cue vs Home cue:** system surfaces already render their own real state; keep it. A new Home selection need not silently replace an ongoing companion.
- **Absolute companion end time:** useful lifecycle information for the optional finite Live Activity; it is not numeric practice duration or pressure-inducing countdown. Keep `Text(endsAt, style: .time)` rather than a timer style.
- **Static widget color:** the current monochrome/transparent accessory follows the lock-screen host and wallpaper. Do not force cobalt ink or a mineral rectangle behind it merely to match the app.
- **Independent static timeline:** four civil-calendar periods remain separate from optional companionship. No need to add frequent refresh, notification schedules or per-unlock changes.
- **Native island black:** intentional system surface, not a missing V2 dark-mode background. White/light ink there is appropriate; do not add a pale island backing.
- **No artwork animation:** correct for these glanceable surfaces and Reduce Motion. The signature app artwork should not follow the user into the island.
- **No mandatory duration/step/progress metadata:** current extension no longer announces practice seconds. Do not reintroduce them for visual balance.

## Primary platform references

Root independently checked the current Apple primary sources during this audit: [Live Activities HIG](https://developer.apple.com/design/human-interface-guidelines/live-activities), [activityBackgroundTint(_:)](https://developer.apple.com/documentation/swiftui/view/activitybackgroundtint(_:)), and [Creating custom views for Live Activities](https://developer.apple.com/documentation/ActivityKit/creating-custom-views-for-live-activities). Their material/contrast guidance supports the recommended default system backing and actual customized-lock-screen/reduced-luminance verification. In particular, a nil activity background tint uses the default system background material.

## Approval-sized patch and validation boundary

Recommended root decision: approve **one Widgets-only patch** for native contrast-safe lock-card styling, consistent presence symbol, medium invitation weights, concise consistent action hints and an adaptive footer. Keep timelines, `MindfulnessAttributes`, identifiers, deep links, stale states and all activity service logic intact. Icon recoloring can be a separate root-owned palette-only edit.

Then use released QA/review devices only for one batched native comparison: actual lock card (light/dark), compact/expanded island, inline/rectangle and accessibility-size text. A second bounded confirmation is warranted only if that comparison exposes a concrete defect. Xcode preview or code contrast is insufficient to close the actual composited-contrast finding. Always On remains a physical-device limitation unless separately observed.


## Approved implementation and native verification — 2026-11-07 02:26 CST

Applied `artifacts/system-design-v2/planned.patch` to **Widgets/NowMindfulWidgets.swift only**: nil native background tint, semantic primary/secondary lock-card text, no added reduced-luminance opacity, medium invitation weight, consistent `轻点，留在这里` action/AX hint, `circle.lefthalf.filled` matching the 此刻 tab, pale-blue island symbol, and `ViewThatFits` horizontal/stacked footer. Original system families, IDs, schedule, state, routes and stale content are retained. No AppIcon edit was made.

Candidate and final source typechecked against the installed iOS17 simulator SDK. Full app/extension builds ran through the native test scheme with own `build/SystemDesignV2DerivedData` on **preview0165 only**.

| Native run | Result | Meaning |
|---|---|---|
| `artifacts/system-design-v2/light/TestResults.xcresult` | 1 passed, zero failures, 45.298s | Real request/foreground recovery/end; actual compact, expanded and lock-screen host captures. Device getter was light and app was visibly light. |
| `artifacts/system-design-v2/dark-request/TestResults.xcresult` | 1 passed, zero failures | Same actual system-host cycle under visually confirmed dark OS appearance. |
| `artifacts/system-design-v2/large-dark/TestResults.xcresult` | 1 failed before request | Existing test waited for lazy offscreen start/end controls before scrolling. Failure screenshot/tree show the companion introduction rather than missing widget content. Preserved, not counted as a pass. |
| `artifacts/system-design-v2/large-dark-after-start/TestResults.xcresult` | 1 failed late | Public AXXXL switch after a real start produced readable enlarged native lock/expanded cards, then old harness waited for an offscreen End row on foreground return. Preserved; not a lifecycle pass. |
| `artifacts/system-design-v2/large-dark-fixed/TestResults.xcresult` | **1 passed, zero failures, 53.612s** | After root-approved test-only scrolling fixes, the actual AXXXL start/recover/end cycle passes. Enlarged card/invitation/footer were inspected without lost text or clipping. |

Root approved a bounded companion-control helper update in `Tests/SystemSurfaceTests/SystemSurfaceTests.swift`: initial recovery, start, active state, foreground return, restored start and teardown scroll to native lazy List controls before requiring them. This uses public gestures. The expanded-only text probe now matches the approved copy; no private preferences or injected host were used. It does not weaken lifecycle assertions or classify an actual clipping defect as a harness issue.

### Actual rendered contrast and appearance

The new native lock card is **black with opaque white primary text and gray secondary text** in the inspected host, instead of the old yellowish glass/pale ink. In the captured AX-frame text crops, primary glyph interiors are RGB `(255,255,255)`, secondary glyph interiors `(141,141,147)`, backing `(0,0,0)`: **21:1 primary and approximately 6.36:1 secondary**. The compact/expanded pale-blue circle remains legible on native black. Measurements are in `artifacts/system-design-v2/composited-contrast.json`; antialiased glyph edges were not treated as foreground colors.

The backing appearance is an **observed system-host result**, not a promise that nil material always paints pure black on every wallpaper, OS or hardware luminance state. The native fallback beyond the approved default material was unnecessary for these observed captures. Always On/reduced-luminance hardware acceptance remains deferred.

Dark mode is supported by actual system UI evidence: `artifacts/system-design-v2/dark-request/system-settings.png` visibly shows black Settings panels and white text, not merely a getter or app override. After testing, original light/large settings were restored; `restored-appearance.json` and `restored-light-system-settings.png` record the restored values and visibly light Settings. The QA17BB agent's separate appearance diagnosis is not generalized to this preview device.

### Reviewable final captures

Each run has `attachments/manifest.json`, native AX trees and human-named PNGs in `screenshots/`:

- `light/screenshots/activity-04-notification-center-lockscreen-host-candidate.png`: actual new lock card plus existing real rectangular widget.
- `dark-request/screenshots/activity-03-island-long-press-result.png`: actual expanded island under confirmed dark OS.
- `dark-request/screenshots/activity-04-notification-center-lockscreen-host-candidate.png`: actual dark-mode lock host.
- `large-dark-fixed/screenshots/activity-03-island-long-press-result.png`: enlarged expanded invitation/action/end time, legible and unclipped.
- `large-dark-fixed/screenshots/activity-04-notification-center-lockscreen-host-candidate.png`: enlarged real lock-card invitation and footer.
- `large-dark-fixed/screenshots/activity-05-ended-app.png`: native companion returned to inactive after real end.

No new actual minimal-island presentation was forced: doing so would need another competing activity or separately supported StandBy setup. Its existing native region remains compiled with the same geometry and updated quiet symbol; this is not mislabeled as new runtime proof. Static inline was not re-placed in this pass; its prior actual-host placement/tap/persistence evidence remains distinct from this styling validation.

Preview0165 is released with no activity left by these tests. The soak session/service/lifecycle and dedicated soak device remain untouched. No commits were made.
