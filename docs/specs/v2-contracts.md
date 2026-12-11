# 此刻正念 v2 — Implementation contract

This is the current contract. It supersedes the timed prototype in Git checkpoint9c789fa and prior docs/contracts.md. User authorized autonomous10h redesign through2026-11-07 08:16 Asia/Shanghai; explicit criticism: tasklike countdowns, crude/template UI, weak motion. Root selected「光的间隙」from docs/research/design-v2.md.

## Non-negotiable behavior
- No numeric practice duration, countdown, progress bar, step count, completion/score/achievement, automatic text change or auto-end in any visible or accessibility surface.
- One concrete anchor + one supporting acceptance/return cue remain stable indefinitely. Optional「多一点引导」opens the existing textual guidance as unnumbered prose.
-「到这里就好」and top close dismiss immediately. No closing/intermediate/confirmation/summary page.
- Background pauses only graphics. Foreground automatically restores same content and continues permitted graphics at preserved phase. No interrupted/resume task state.
- A per-visit text-hide toggle and motion-freeze toggle are optional quiet controls. System Reduce Motion always overrides; settings also has global artwork motion switch.
- History means recently opened, never mindfulness achievement. One opened record per actual presented visit, no fake time.
- Native quiet lockscreen widget and user-started8h ActivityKit stay independent. No ordinary notification permissions/schedules, audio, remote push, trackers, account, or backend.

## Ownership
Core/state agent: Shared/Core/**, App/State/**, Package.swift, Tests/CoreTests/**, Tests/StateTests/untimed files. Do not edit App/Services/MotionDriver.swift.
Content agent: Shared/Resources/practices.json and sources.json, scripts/validate_content.py, Tests/ContentTests/**, docs/research.md.
UI lead: App/UI/** EXCEPT ContourField.swift and PresenceField.swift; App/Assets.xcassets/AccentColor and LaunchBackground colorsets; docs/reports/ui-v2.md.
Motion artist: App/UI/PresenceField.swift, App/UI/ContourField.swift adapter, App/Shaders/**, docs/reports/field-v2.md. Runtime MotionTimeline is ready and must be reused.
Root: App entry/project/build tooling, Widgets styling, long soak, integration, native UItests/review/delivery. No agent commits without root.

## Core content
Practice keeps id/family/title/subtitle/invitation/purpose/context/sourceIDs/evidenceNote/closing.
Invitation length is at most 16 Unicode code points, without normalization (Swift `unicodeScalars.count`, Python `len`). Combining marks and ZWJ count separately; a non-BMP character counts once.
Add REQUIRED String anchorText and supportText. Copy baseline is18pairs in docs/specs/practice-v2.md; editorial refinements may improve brevity without erasing acceptance/safe alternatives.
Remove durationSeconds from Practice and PracticeStep; source catalog is bundled, not persisted user data, so no legacy-catalog schema migration needed.
PracticeStep keeps text only. steps remains3–4paragraphs for optional guidance, not a sequence to complete.
closing remains data-only: neither the practice nor optional guidance renders it, and it never drives an exit/completion state.
All public models stay Codable/Hashable/Sendable as appropriate. Update fallback to complete anchor/support and no clinical claim.
PracticeCatalog API remains load(bundle:), practice(id:), routablePractice(id:), practices(in:), sources(for:), suggested(at:calendar:), fallback. Revise validation from duration to anchor/support/source integrity. All18 IDs preserved.

## Preferences and history
UserPreferences adds motionEnabled:Bool=true; custom decode defaults true when legacy JSON lacks it. Existing appearance/haptics/favorites/onboarding preserved.
PracticeRecord adds kind: PracticeRecordKind (legacyTimed, opened). Missing kind decodes as legacyTimed.
durationSeconds:Int? and completed:Bool? are legacy-only data. Old values/date/UUID survive unchanged. New opened records encode neither measurement field.
Retain LocalStore API preferences/records/append/clearHistory/reset and same namespaced history key;100-record bound/UUID dedup unchanged. Existing stored legacy records and new records can coexist.
Expose an opened factory or public initializer used by AppModel; retain legacy initializer overload for migration tests.
No duration/complete labels in new UI. Clear history preserves favorites and truly clears all history fields.

## Untimed session and AppModel (App/State)
Keep @MainActor @Observable AppModel init(catalog:store:companion:), selectedTab, presentation coordination, sheet/cover, handle(url:), becameActive()/becameInactive()/systemTimeChanged(), haptic(), toggleFavorite(), clearHistory(), reset(), start(practice:).
Add recordOpened(sessionID:UUID,practiceID:String,at:Date).
Keep records newest-first for UI.
Keep suggestion:Practice and add selectFamily(_ family:PracticeFamily). Manual family choice selects a stable practice in that family (no random reshuffle). Persist only within current app model; no history recorded by home selection.
Remove save(elapsed:completed:) from new flow, old PracticeSession timer, PracticeClock and obsolete clock harness.
PracticeSession public API:
- init(practice: Practice)
- let sessionID: UUID and practice: Practice. openedAt is a read-only Date? for callers and starts as nil.
- mutable textVisible:Bool=true, motionAllowedByUser:Bool=true
- didPresent(model:at:) sets openedAt and records the visit on first presentation. The date defaults to the current time. Later appearances keep the original timestamp.
- func dismiss(): idempotent local close bookkeeping only; no timer/measurement/completion.
No phase closing, no isInterrupted, no elapsed, no finished, no stepIndex.
Core agent may use a pure Foundation VisitState for testing the idempotency; UI only needs the API above.
PresentationCoordinator queues destination changes until dismissal completes. A link back to the current practice closes any guidance or source sheet and preserves the visit, including text visibility and the motion setting.

## Shared graphics API (artist)
enum FieldPresentation { case invitation, immersion, miniature }
struct PresenceField: View {
  init(family:PracticeFamily, presentation:FieldPresentation = .invitation, animated:Bool = true, reaction:Int = 0)
}
Use existing MotionTimeline(animated:frameInterval:) { elapsed in … }; root will expose optional frameInterval default1/30. miniature is static; invitation<=20Hz, immersion<=30Hz. ReduceMotion/background/visibility handled by timeline.
reaction is a user-action trigger for one subtle spatial light response, never a repeated pulse or practice progression. Ignore it under ReduceMotion. Decorative AXhidden and allowsHitTesting(false); UI may attach optional taps to the surrounding background, never as sole control.
Two material families: 8–14 large translucent dimensional petals with occlusion/refraction-like lighting for breath/hands/feet; continuous broad luminous field for sound/sight/emotion. No isolated icon/ellipse rosette, sharp ribbon flames, randomparticles or global breathing metronome.
Original local Metal colorEffect + bounded Canvas layer preferred. One shaderpass, text unaffected, numerically stable, no externalruntime dependencies. Metal toolchain27B47 installed.
Keep compatibility ContourField(family:animated:) adapter forwarding to PresenceField so transitional previews/builds can compile. Artist may use standalone local prototype harness but finalproof must be native app.

## UI direction (lead)
Read docs/research/design-v2.md fully; currentprototype is anti-reference, not visual authority.
Mineralwhite#F4F6F8 / deepblue#111A25, ink#243345 / light#E8EFF5, secondary#5C6C7D /#AABAC9, interactive#345F91 /#A7C9EE. Dynamic AccentColor assets for nativecontroltint.
System Chinese typography, regular/medium invitation instead of oversized bold article. Stable text zone. Native navigation/tabs/forms/sheets,44ptactions,largeType/ReduceMotion/VoiceOver.
Home is invitation-first with lockscreen presence reachable in first screen; continuous light enters from edges/side, not old isolated centered hero+metadata+largegreenbutton stack.
Practice is immersive, quiet, stable anchor+support, visible one-tap exit, optional guidance/more controls. No playback control strip. User can look away without missing content.
Library is concise native rows with specific contexts; no repeated category+seconds metadata. Favorites practical, no counts as goals.
Settings: appearance, artwork motion, optional haptics, unifiedpresencehelp, sources/privacy,recentlyopened/data deletion.
Microinteractions tied to actions: family text/art crossfade, entry/exit continuity, saved icon morph, nativepress feedback, sheet/disclosure flow; no scatteredentrance fireworks or task success feedback.
Keep RootView(model:) and existingroute/sheet model shape. Add no external integration or clinicalfeature.
Evidence UI says original prompts and publicsourcecontext; remove self-referential AI-workprocess wording, but retain actual evidence limits. Original research durations remain in citations.

## Runtime/testing
Simulator standard27.2 build24B8117 compatibleiPhone16Pro. QA17BB6E55-DB12-4182-BD8C-BD1E43A3AE08; review0165D584-9827-4E54-BF93-2B3C434C3EA8; small6342493B-31D3-43B1-BE02-FD3EC8180D92.
Dedicated8hsoak81825882-00A2-4735-AD69-4844784DF11D: DO NOT install/launch/end/reboot there without root.
Root owns integratedxcodebuild. Agents may typecheck scopedfiles; coordinate any needed simulatoruse.
Meaningful tests: anchorstablepast70s, no tasksemanticsinAXtree, immediateexit, guidancefreeopening, onevisit/appearance, oldrecordmigration, favorites, warmURLcoordination, actualmotionpixels+movie andzerochangeReduceMotion, light/dark/override, SE3AXXXL.
No claiming staticart/compiledshader proves motion. Phonehardware remains deferred.
