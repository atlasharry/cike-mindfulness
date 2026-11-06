# V2 native UI — implementation and verification

2026-11-06 / branch `redesign/quiet-presence`.

## Implemented structure

- Home is one continuous light space beneath the native inline title. The first control opens unified lockscreen help. The current anchor and support are immediately useful, above a compact native `留在这里` button. Six stable family choices sit at the lower edge; changing family crossfades the text and artwork together. No history, second slogan, timing metadata, isolated illustration box, or full-width entry block.
- Practice uses stable anchor/support text over a quiet upper region, with the luminous field in the lower space. Native close exits immediately. Bottom safe-area controls offer optional guidance and `到这里就好`. Text hiding and per-visit artwork freezing live in the more menu. Favorite remains an explicit toolbar action. No progress, clock, step number, closing page, auto-change, or resume screen.
- Guidance is an independently dismissible native sheet with all paragraphs and the optional closing text, unnumbered. `回到这一刻` restores the same practice text state. Sources are available both from the more menu and guidance.
- Library uses native family sections and two-line context rows. Saved items have a quiet symbol; native swipe actions also expose saving. Family and favorites filters do not turn into a course progression.
- Settings uses native grouped controls for appearance, artwork motion, entry haptics, lockscreen help, evidence, privacy, recently opened, and data deletion. History rows show title/date and reopen the practice; no timing/completion measurements are read by the UI.
- The unified lockscreen sheet distinguishes manually added widgets from user-started live activity. It uses actual `CompanionService.isActive`, support/error information, and end time. It never infers widget installation.

## Appearance and accessibility

Mineral white / ink blue surfaces and cobalt tint are shared across screens. Native tint resolves through `AccentColor` dynamic asset, including sheets and in-app appearance overrides. Launch background has the matching adaptive surface.

Chinese text uses semantic system fonts, natural wrapping, regular title2 invitation text, body support, and separated paragraphs. No minimum scale factor or font shrinking. Accessibility text sizes remove decorative fields, allow content to scroll, retain the exit in the bottom safe area, and give invitations priority. Artwork is hidden from accessibility in the field component. Controls use at least 44-point targets.

Motion is tied to actions: family crossfade, native presentation/dismissal, and saved-symbol replacement. Reduce Motion disables authored transitions and symbol replacement. Practice detail sheets pause drawing without changing the practice. Home artwork runs only while its tab is visible and no root modal is presented. Global motion preference is passed to both home and practice fields.

Palette math on flat specified grounds (not a substitute for composited screenshot inspection): light primary 11.86:1, secondary 4.98:1, tint 6.07:1; dark primary 15.10:1, secondary 8.83:1, tint 10.21:1. A ground-colored upper fade protects text from the artwork; native captures still need visual/composited inspection.

## Coordination

`RootView(model:)`, root sheet/cover bindings, `presentationDidAppear`, and `presentationDidDismiss` remain intact. No coordinator or state files were edited by UI lead. Practice records its first appearance through the guarded `PracticeSession.didPresent(model:)`; dismissal only calls the new `session.dismiss()` and native dismiss. No `onDisappear` save exists.

Artist controls `PresenceField`, `ContourField`, and Metal. Agreed layout: full available home/practice viewport, text at x28 in the upper region, lower/right environmental artwork. No simulator or integrated Xcode build was run by UI lead; root owns those checks and the dedicated eight-hour soak remains untouched.

## Checks so far

- All App + Shared/Core + Shared/Activity Swift sources typechecked with iPhoneSimulator 27.2 SDK, arm64 iOS 17 target: exit 0, including the explicit Reduce Motion symbol-transition gate.
- Source scan found no durationSeconds, stepIndex, finished/paused session state, or old countdown/completion copy in owned UI. The only `完成` is the actual system button named in widget installation instructions.
- Native visual captures, small-phone / accessibility / dark-mode inspection, route regression tests, and actual motion videos are pending root integration. No claim of native visual or runtime acceptance yet.

## UI identifiers

Existing tab, home.start, home.companion, onboarding.*, practice.{id}, library.*, settings.*, companion.*, session.close/favorite/sources and sheet.done identifiers are preserved where the action remains. Changes:

- `home.anchor`, `home.support`, `home.family.{hands,feet,sound,sight,breath,emotion}`
- `session.anchor`, `session.support`, `session.end`, `session.guidance`, `session.more`
- `session.toggleText`, `session.showText`, `session.toggleMotion`, `session.sourcesButton`
- `session.detail.close`, `session.guidance.content`, `session.guidance.return`
- `settings.motion`, `history.content`, `history.open.{recordUUID}`
- `companion.widgetGuide` opens the persistent-widget instructions inside unified lockscreen help.

Removed IDs represent removed behavior: home.widgetGuide duplicate route, settings.widgetGuide duplicate route, session progress/pause/complete. `sheet.done` now reads `关闭`, retaining automation compatibility without task-completion language.

## Native evidence correction batch — 2026-11-07

The first integrated suite exposed three specific issues. This batch is limited to those issues; it makes no content or navigation redesign.

1. AX tree `artifacts/untimed-v2-ui/20261106-233612-26634/attachments/87FCC1D3-EB6F-421B-8275-C071C4DABF53.txt` lines 207–208 showed both footer buttons inheriting `session.title`. Removed that identifier from the parent GeometryReader/navigation content. The visible native title remains; tests should identify the screen using `session.anchor` or the navigation bar title. The dedicated footer IDs remain `session.guidance` and `session.end`.
2. The same tree reported text-sized footer accessibility frames. Moved the minimum 44/48-point frames and rectangular content shapes inside each Button label. Native button styling is retained.
3. First home and maximum-type captures showed dark ink on the cobalt prominent button. Added adaptive `onAccent` (white in light appearance, blue-gray ink in dark appearance) explicitly on PrimaryButton's label, preventing ancestor foreground inheritance.
4. Practice capture `05-practice-at-entry.png` showed a straight artwork cutoff above the footer. The PresenceField background now belongs to the outer stage after `safeAreaInset`, covering the text and footer together. Existing upper text protection and bottom control fade remain.

All App + Shared/Core + Shared/Activity sources pass simulator SDK typecheck after this batch. Owned Swift diff whitespace check passes. Native rerun must confirm footer IDs and actual target frames, button contrast in both appearances, and the continuous field boundary; code/typecheck alone does not establish those runtime outcomes.
