# V4 interaction motion

Scope: RootView, PracticeView, Theme, LibraryView. No navigation, core, settings, artwork geometry, shader, or motion-clock edits by this UI task.

The focal interaction is changing the attention family: the selected background moves to the new choice, its symbol becomes more prominent, and the current field arrives visibly. Reading text updates immediately; it is not an outgoing/incoming animated duplicate.

| Interaction | Implementation |
| --- | --- |
| Press | 120 ms scale/opacity response on native Button semantics. No custom gesture recognizer or delayed action. Scoped animation affects only press transforms, so it cannot shorten the selected-background spring. Hit shape retains layout bounds. |
| Family selection | 400 ms matched-geometry selected background; selected symbol scale 1→1.16. The model changes immediately and Start reads that same current suggestion. |
| Field handoff | Retain the previous live field for 90 ms while the new field appears. Fade the new panel over it for 510 ms. Both fields keep their family IDs. A reversal reuses the pair. A third selection keeps the dominant field and replaces the other one. |
| Entry/unfurl | Ordinary native full-screen cover retained. Artist owns the single0.55-second internal wake on appearance/family change; no duplicate page zoom or extra UI scaling. |
| Hide/show reading | 160 ms opacity response; stable cue, scrims and direct exits retained. Existing one-shot field reaction remains tied to the real text change. |
| Bookmark | Immediate state change, fast1.8× native symbol replacement and120 ms press response; no reward flash or extra haptic. |
| Library | 340 ms native list filtering/reflow; short filter-label fade, favorite-symbol replacement and row press response. |
| Guidance | Ordinary native sheet/push structure, responsive buttons and a short presentation transaction; no paragraph-by-paragraph entrance. |

Reduce Motion removes spatial press/family/symbol movement and field handoff, retaining only brief opacity feedback. Global artwork motion off also removes the field handoff. Existing large-standard intrinsic scrim, AX text-first art omission, AX hidden-text art reveal, opaque AX footer, coordinator callbacks, and IDs remain intact.

## Optional phase haptics integration

PracticeView now owns a BreathHapticFeedback instance and receives only PresenceField's actual `onBreathPhase` callback. Playback requires breath family, explicit `breathingHapticsEnabled`, permitted artwork motion, visible artwork, active scene and Reduce Motion off. A closed gate, disappearance or close stops feedback immediately. There is no independent phase/timer, catch-up queue, automatic preference change, or exit delay. The service/preferences and actual visual callback are owned by the other assigned tasks.

## Verification boundary

Whole App + Shared/Core + Shared/Activity simulator SDK typecheck passed without diagnostics against the iOS17 deployment target. No integrated build, project regeneration, simulator interaction or commit by this UI task. Root/QA must judge the actual video: fast first response, clear family selection, entry unfurl, rapid taps, reduced-motion behavior, and no doubled reading text. Physical haptic feel is not established by simulator compilation.


## Softer Home handoff

The original handoff lost most visible artwork in the first 232 ms of the sound-to-breath switch. The bloom became clear at 497 ms. [Initial native frames](../../artifacts/motion-v4-qa/20261107-091221-early/family-switch-0-.25-.5-1-2-native.png)

The revised handoff immediately updates the invitation and Start action. The prior live field stays underneath for a 90 ms establishing interval. The incoming field and its opaque ground then gain opacity together over 510 ms, using a smoothstep curve with zero endpoint velocity. The artist's field handles its own material entrance. A steady Home uses one renderer and a transition uses two. Rapid selections reuse the current pair when reversing direction, or retain the visually dominant family when switching to a third. Cleanup checks the active transition ID. Scene inactivity, disappearance, Reduce Motion, the global artwork setting, and a covered Home settle the artwork on the current family.

A new native recording is required to judge whether the initial gap has been resolved and whether rapid taps feel continuous. Root owns the integrated build and capture.
