# Motion V4 — perceptible living artwork

Status: production code/API ready; pure timing tests and compiler/GPU numerical checks pass. **Native continuous-video acceptance is still required.** This revision follows the user's explicit rejection of almost-static motion and replaces the former ultraquiet kinematic thesis. It does not add a practice duration or auto-end.

## Motion contract

| Family | New visible mechanism |
| --- | --- |
| Breath | 8-second open/close cycle: radial length 0.72–1.10, roots spread, petal fans turn and tilt from edge-on toward open faces. The common opening sample controls the actual geometry. |
| Hands | 7.2-second opposing fan motion: contact roots separate/rejoin by up to 0.10 field units per side; length, width, angle and surface tilt unfold together. |
| Feet | 6.4-second travelling support transfer: phased faces rock in depth and roll through the foreground bowl; foreground attachment stays low. |
| Sound |Broad crests travel laterally; near/far wavefront positions, thickness and caustic edges transfer independently. |
| Sight |Light curtains stream vertically while folding laterally; foreground width and rear curtain separation change. |
| Emotion |Three persistent volumes move on unequal tracks, change shape through a warped domain, and pass through a moving, sided overlap edge. No volume is erased as an outcome. |

Individual field oscillators now span 6.4–10 seconds. This is not merely a multiplier on the previous slow angles: roots, fan relationships, depth/tilt, wave advection, volume centres and widths are animated. The existing mineral palette and fixed reading masks remain.

A 0.55-second cubic-eased material unfurl runs on permitted appearance, foreground/resume and family change. Petal width/length/tilt unfold; the shader's material space expands into place. No external whole-page scale is required. Retaining Home's field identity is supported through `onChange(family)`. The ongoing cycle continues after the wake, and the wake is not the sole source of visible motion.

Render targets are 60 Hz immersion and 30 Hz invitation. Miniatures remain static. These are requested scheduling rates, not a measured hardware frame-rate claim. The bounded renderer remains one colorEffect pass, 6/10/12 membranes and one shared shadow layer.

## Breath phase API

`PresenceField(family:presentation:animated:reaction:onBreathPhase:)` preserves existing callers. The new final parameter is optional, defaults to nil, and has type `((Bool) -> Void)?`: true means opening, false means closing.

`PresenceRhythm.breath(at:)` is the shared pure source. It returns `openingAmount`, `isOpening` and monotonically advancing `halfCycle`; its period is 8 seconds, with reversals at 4, 8, 12… active seconds. Phase reduction occurs in Double before shader Float conversion.

The field attaches a SwiftUI `onChange` to the half-cycle sample actually supplied to the displayed frame. Canvas and Metal perform no callbacks or state mutations. Delivery requires: breath family, visible view, permitted motion, exactly one adjacent boundary, and the wake window completed. There is no initial callback, no skipped-boundary replay and no foreground catch-up event. UI/root separately owns opt-in preference and haptic device behavior.

## Gates

The existing `MotionTimeline` was not changed. System Reduce Motion, manual/global motion flags, scene activity and view visibility continue to stop the timeline. The local monotonic wake/response clock uses the same gates and preserves its current value when stopped. Triggers are ignored when motion is disallowed. No wall-clock timer, delayed dispatch loop or background activity was added.

## Verification

- `swift test --filter PresenceRhythmTests`: 5 tests passed. Covers reversal boundaries/direction, periodicity with advancing identity, monotonic opening/closing and meaningful first-two-second excursion, long-time stability, negative/nonfinite inputs.
- Scoped iOS 17 simulator Swift typecheck passed, including existing compatibility adapter and unchanged MotionDriver.
- iOS simulator Metal compilation passed.
- Actual linked Metal GPU numerical check: 648 cases over six families, both schemes, reaction states, three wake states and short/long times; **2,654,208 samples, zero nonfinite or non-premultiplied pixels; maximum alpha 0.8198242**. Temporary numerical harness only, no new proof-gallery sprawl.
- Whitespace check passed. No project regeneration, main-page edits or Simulator use by this task.

The checks above do not establish perceived motion, frame pacing, wake visibility or runtime haptic alignment. Parent-owned native recordings must examine the first 0.5–1 second, meaningful shape change over 2 seconds, complete cycles, and stop/resume/Reduce Motion. A small changed-pixel count is not sufficient acceptance.

Source hashes at handoff: `PresenceField.swift` 33214c5627c486ab277ac4b0cc2ff3aff115b27c06f1f3100bee62a821e6534e; `PresenceLight.metal` baebe9e1d6dfa861eee4451df70d469c47e0b685ed4ddbe8de0a79ca5b01454f. New shared timing source and its test must be included by the parent's next project generation.

## Softness refinement after review of 414e098

The user approved the motion amplitude and asked for a softer feel. Breathing still uses the shared eight-second sample for radial length from 0.72 to 1.10 and turns at four-second boundaries. At the closed turn, face width rises from 0.85 to 0.96 of its authored width and added tilt falls from 0.64 to 0.35 radians. A per-petal delay of 0.01–0.08 in normalized opening fraction affects the secondary fan and curl between turns. Its displacement and velocity reach zero at both reversals. The hands use the same easing for secondary tilt and curl across their two fans.

The 0.55-second wake now starts and ends with zero velocity. Petal faces begin at 74% of their current width, with up to 0.16 radians of extra tilt. The one-shot text visibility response reaches its existing gentle light level at 0.19 seconds, then settles by one second. Both intervals use the gated foreground clock.

A comparison of 4,536 individual membrane samples against 414e098 found exact agreement for breath roots and radial lengths, hands roots and main fan excursion, and the full steady feet geometry. At the closed turn, the median projected breath face width increased by 63%. At wake start, it increased to 3.23 times its review-build width. Five rhythm tests, iOS 17 Swift typecheck and Metal compilation passed. The GPU numerical audit again passed all 2,654,208 pixel samples. The softened `PresenceField.swift` hash is `b97759b98746be262820c181e08ff5c51748f8ef457102384e296ab287d34b7e`. Perceived softness awaits the next native recording.
