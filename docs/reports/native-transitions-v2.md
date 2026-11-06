# Native transition prototype — bounded V2 craft pass

**Current disposition: Home zoom prototype removed after native video review. Ordinary native full-screen presentation is restored on every supported OS. The following prototype design/compatibility notes are historical evidence, not shipped behavior. Quiet footer, guidance wording, and text-toggle light response remain.**

2026-11-07. Baseline: `271e7af`. Scope: `App/UI/RootView.swift`, `App/UI/PracticeView.swift`; no routing/state/service/project changes.

## Intended experience

On iOS 27+, only an explicit Home `留在这里` action can opt into the native zoom presentation. Its source is the existing continuous home viewport containing the invitation and artwork, excluding the navigation and tab bars. No card, decorative border, tiny-button zoom, duplicate source in Library, or new gesture is added.

The root owns one namespace and a `HomeLaunchOrigin` holding the practice snapshot and stable `home-invitation:<id>` source ID. Home continues displaying that snapshot throughout the cover, even if the suggestion changes in the background. The source is cleared **before** the existing `presentationDidDismiss()` callback handles queued destinations. Library, history, onboarding, and URL routes have no origin and retain ordinary presentation.

The navigation transition modifier is attached to the `PracticeView` root, outside its NavigationStack. `PracticeSession` remains owned by the same PracticeView state. Interactive cancellation does not call `session.dismiss()`, clear the source, save a second record, or trigger another haptic. Explicit exit still invokes the existing immediate-dismiss path.

## API and compatibility

Apple explicitly describes zoom with `fullScreenCover` and `sheet` in [Enhance your UI animations and transitions, WWDC24 10145](https://developer.apple.com/videos/play/wwdc2024/10145/). Its lifecycle discussion is the reason source cleanup uses actual dismissal, not the start of a drag.

The installed iPhoneSimulator 27.2 SwiftUI interface confirms:

- `matchedTransitionSource`, `.navigationTransition`, `.zoom`, and `.automatic`: iOS 18+.
- Public `AnyNavigationTransition`: iOS 27+.

The prototype deliberately gates both source registration and zoom presentation to iOS 27+. One modifier uses `AnyNavigationTransition` to switch between zoom and automatic when Reduce Motion changes, without changing the enclosing view type. iOS 17–26 retain the ordinary native cover. Although zoom itself exists from iOS 18, this prototype requires the public eraser so live accessibility changes preserve session identity. Core functionality and the graphical field retain their iOS 17 minimum.

A small compiler probe confirmed that passing `any NavigationTransition` directly into the opaque modifier does not provide an iOS 18-compatible eraser (`any View cannot conform to View`). No underscored protocol implementation or private API is used.

## One meaningful light response

Both existing text controls use a shared `setTextVisible` function. A real visibility change increments `PresenceField.reaction` once; no-op requests do not. The existing field consumes this as a single spatial light response. It retains its own Reduce Motion, user freeze, global motion, scene, and visibility gates. No reaction is connected to favorites, elapsed time, lifecycle events, or exit. No new persistent rendering clock was added.

## Verification completed

All production App + Shared/Core + Shared/Activity Swift files typecheck against the iPhoneSimulator 27.2 SDK with an iOS 17 deployment target: exit 0. Owned-file whitespace checks pass. No integrated build, simulator operation, project regeneration, or commit performed by UI lead.

This is a prototype pending native video judgment. Passing compilation does not establish that zoom is visually appropriate; revert the transition if it distorts the text/art or feels like entering a card.

## Root native verification plan

1. Record a normal Home entry and exit with both a petal and flowing-light family. Confirm continuity, readable text, no blank flash, source restoration, and no visibly artificial card shape. Compare with baseline ordinary cover.
2. Start an interactive dismiss, reverse direction, and cancel. Confirm same anchor/support, favorite state, text-hidden choice, manual motion choice, one history UUID, and no repeated entry haptic. Then exit once successfully.
3. Send a different-practice URL while a Home cover is open, including while a guidance sheet is open. The coordinator must dismiss the old cover, clear the Home origin, and show the queued URL using ordinary presentation. Repeat with a URL to the same practice ID to catch accidental source reuse.
4. Launch from Library/history and a cold URL. Confirm ordinary cover even when the referenced practice is the current Home suggestion. No missing-source fallback is assumed or relied upon.
5. Enable Reduce Motion before Home entry, then toggle it while a cover remains open on iOS 27. Confirm no session recreation, no extra visit, unchanged content and controls, static art, and automatic transition on exit.
6. Change the suggested family/time while Home's cover is open through a controlled model test or clock boundary. On dismissal, the source must remain the captured practice until the dismissal callback; only afterward may Home return to the current suggestion.
7. Hide then show text and record the field. Expect one subtle spatial response each, no repeated pulse. Under Reduce Motion/global motion off/manual freeze, expect no field movement and no deferred burst when motion is later permitted.
8. Repeat first-screen and exit reachability at large accessibility sizes; source has the same meaningful content region even when decorative art is absent.

Known evidence limit: installed runtime is iOS 27.2; iOS 17–26 standard-presentation deployment compatibility is compiler-checked, not runtime-verified in this pass.

## Focused UI craft correction after independent native critique

Read `docs/reports/experience-critique-v2.md` and limited the UI change to its direct-exit and guidance findings. The normal-size footer is now a single line: `多一点引导` in readable secondary text and `到这里就好` in accent/medium text. Both are unfilled native text actions with minimum 44-point label-side hit regions and rectangular content shapes. Accessibility sizes use a vertical layout with natural text sizing; no font shrinking. Footer padding/fade is shallower, freeing the lower field while keeping the controls readable. The direct-exit handler and both control IDs are unchanged.

Optional guidance no longer appends `practice.closing`; its existing dismissal button now says `收起引导`, with the same `session.guidance.return` identifier. It dismisses only the guidance sheet and restores the same practice. Source links and all original guide paragraphs remain. No catalog/schema/core edits were needed.

Home-only iOS 27 zoom and the one-shot text visibility light response are retained unchanged. Home geometry was shared with the artist for a feet-only invitation composition adjustment; UI did not move text, source bounds, controls, or the home gradient.

Whole-production simulator SDK typecheck passes after the UI batch. Native verification should recapture normal/dark and maximum-type footers, inspect actual >=44-point hit regions, confirm `收起引导` returns to unchanged content, and judge the remaining Home transition on continuous video. The previous eleven-test pass describes the preceding build, not this unrecorded craft batch.

## Prototype assessment and removal

The focused native run passed **4/4 functional cases** on iOS 27.2, including routing, same-ID queued URLs, live Reduce Motion state preservation, and a demonstrated cancelled interactive dismissal. Functional correctness did not establish that the transition suited the product.

The actual recorded entry/exit exposed a rounded inset panel and briefly overlapping Home/practice invitation text. That treatment suggests opening a card and adds visual activity to a quiet space. Root selected the ordinary native cover after comparing the actual presentations. The [native frame contact sheet](../../artifacts/transition-qa-v2/20261107-011213/entry-exit-comparison-frames/contact-sheet.png) contains frames extracted at actual video PTS; the [QA report](transition-qa-v2.md) identifies the raw movies, provenance, timestamps, and precise functional evidence. This UI pass inspected that contact sheet and report; it does not independently claim continuous playback review.

Before removal, the diff of RootView against `271e7af` was checked and contained only the Home-transition prototype. RootView was therefore restored byte-for-byte from that verified baseline: ordinary `fullScreenCover`, unchanged coordinator callbacks, direct Home `model.start(model.suggestion)`, and Home display driven by `model.suggestion`. Namespace, matched source, launch snapshot, transition helpers, and the custom dismissal wrapper were removed together. No custom transition, overlay navigation, or replacement gesture was introduced.

PracticeView was not edited during removal. Its quiet unfilled footer, `收起引导`, omitted closing paragraph, and single light response for a real text-visibility change remain. Theme and artwork were untouched. Whole App/Shared simulator SDK typecheck and owned whitespace check pass after removal. Root owns final integrated regression/capture; the prototype's functional pass is not relabeled as acceptance of the restored build.
