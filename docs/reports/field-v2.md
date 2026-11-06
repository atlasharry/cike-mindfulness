# PresenceField V2 — material and runtime report

Status: first implementation compiled and inspected through a native SwiftUI macOS rendering harness. Integrated iPhone layout, actual continuous iPhone motion, Reduce Motion pixel identity, interaction response, and hardware performance remain unverified by this report. The parent owns project regeneration, iPhone Simulator and final integration.

## Owned production files

- `App/UI/PresenceField.swift`: contract API `PresenceField(family:presentation:animated:reaction:)`; 20 Hz invitation, 30 Hz immersion, static miniature, decorative accessibility/hit-testing semantics.
- `App/Shaders/PresenceLight.metal`: one original SwiftUI `colorEffect`, transparent premultiplied output, no texture sampling or dependencies.
- `App/UI/ContourField.swift`: compatibility adapter now forwards to `PresenceField`. It was replaced only after the parent confirmed the baseline soak was installed and no build race remained.

No changes to `MotionDriver`, theme, content, session state, UI pages, project or simulator state were made by the artist.

## Material direction

The selected 「光的间隙」 direction becomes two related materials. Mineral-blue glass membranes have asymmetric round shoulders, broad tucked roots, curved transmitted faces, turned front lips and partial grazing highlights. The environment continues past the view edge; it is not an ellipse rosette or an image fitted into a central icon slot. A shared ambient shader provides reflected light beyond finite petal geometry.

The three petal mechanisms are structurally distinct:

| Family | Geometry | Motion |
| --- | --- | --- |
| Hands | Ten membranes in two cupped groups, blue and a small apricot face meeting near their roots | Independent subtle tilt and curl around a stable contact |
| Feet | Ten low overlapping shelves whose long faces cross the centre | Small independent depth changes, no vertical bounce |
| Breath | Twelve unequal, offset membranes surrounding an open displaced centre | Each face has its own slow phase; no global scaling or common breathing rhythm |

The continuous fields use broad analytic volumes, rather than closed pointed strips:

| Family | Field |
| --- | --- |
| Sound | Two spatially separated broad wavefronts with transmitted color, a finite shadowed edge and a moving caustic |
| Sight | Asymmetric vertical curtains; blue, aqueous and apricot light separated by gradual thickness and reflected lips |
| Emotion | Three warped blue, aqueous and apricot volumes coexist and intersect; none disappears as a success or cleansing outcome |

The upper region remains quiet and the field's main weight falls lower/right. Final dimensions and text contrast must be judged with the actual UI, not inferred from the artwork alone.

## Concrete iteration

The first native rendering exposed three specific problems: the hand cups were separated too far to imply contact, the feet looked like another pair of upright fans, and the light fields were too close to plain pale gradients. The second implementation moved the hand roots into contact, replaced feet with low crossing shelves, and added shadowed refractive edges and more differentiated density to the three fields. The membrane shadow rendering was consolidated into one shared bounded Canvas blur layer rather than ten or twelve per-shell blur passes.

Durable native harness, twelve light/dark proof images, current source SHA-256 values and verification logs: `artifacts/field-v2-proof/`. Every proof PNG is prefixed `mac-renderer-` to distinguish it from iPhone evidence. Working harness location: `/tmp/presence-v2-proof/`. These are SwiftUI `ImageRenderer` outputs using the actual Canvas code and compiled macOS Metal shader. They are useful material proofs, not iPhone screenshots or proof of live animation. The harness is not included in the app.

## Runtime safeguards

- Existing `MotionTimeline` is reused. It owns scene, visibility, Reduce Motion and preserved monotonic-time behavior; the artwork does not change it.
- The action response is a single broad light lift after `reaction` changes. Its separately gated monotonic clock freezes with the same scene/visibility/user gates. It ignores triggers under Reduce Motion or when static. No repeating pulse or scheduled task is introduced.
- Eight independent oscillator phases are reduced in Double before being sent to Metal. No large Float elapsed time accumulates, and no common reset interval produces a discontinuity.
- The shader uses finite analytic arithmetic: bounded trigonometry, Gaussian terms and smoothstep; denominators have explicit positive floors. No `tan`, inverse singularity, neighbour sampling, ray march, particle emitter or feedback texture.
- Alpha is clamped to 0...0.82, RGB to 0...1, and returned RGB is multiplied by alpha. Native text/controls are outside the effect.
- Petal count is bounded to 10 or 12. One Canvas shadow layer is shared, and the rest is a finite collection of paths and gradients.

## Verification performed

1. Scoped iOS 17 simulator SDK Swift typecheck passed for `PresenceField.swift`, `MotionDriver.swift` and `Models.swift`.
2. Standalone iOS simulator Metal compile passed for `PresenceLight.metal`.
3. Native macOS SwiftUI `ImageRenderer` rendered all six families in light/dark. Inspected hands, feet, breath, sound, sight and emotion variants; no browser rendering was used.
4. An actual Metal compute harness linked and invoked the same `presenceLight` stitchable function. It sampled six families × two schemes × two response states × five elapsed-time-derived phase sets (0, 60 seconds, 8 hours, 10 years and 1e12 seconds), over a 64×64 point grid: **120 cases, 491,520 pixels, zero nonfinite or non-premultiplied pixels; maximum alpha 0.8198242**. This tests numerical safety, not frame rate or continuous motion.

## Remaining integration evidence

- Adapter swap is complete. Parent project regeneration must include the `.metal` source in the app target.
- Actual iPhone screenshots in both themes, with stable text and controls, are the material/layout acceptance evidence.
- At least one continuous petal movie and one light-field movie, plus pause/background/foreground/Reduce Motion checks, must establish real motion and freezing.
- Verify `reaction` in the actual optional interaction and confirm that a static miniature has no ongoing timeline updates.
- Real iPhone frame time, heat, battery use and appearance under ambient light remain deferred; simulator or macOS proofs cannot establish them.

All rendering code is original. External repository code, shaders, assets and runtime dependencies were not copied. Existing design and native-source research documents were used as guidance, with their evidence and licensing limits preserved. The initial Impeccable context command exposed stale warm-paper `DESIGN.md`; the artist followed the newer V2 contract. The parent subsequently confirmed that `DESIGN.md` had been reconciled to V2.

## UI composition coordination

The UI lead specified an approximately 393×560 invitation field with text in the upper-left y100–250 and a 393×710 immersion field with text y42–240. To integrate these bounds, the invitation centre was placed at (0.67w, 0.76h), immersion at (0.57w, 0.69h), and a fixed upper alpha envelope keeps that text zone quiet. Miniatures keep their complete compact composition. This is a static composition mask, not an animated reveal. Further material refinement is paused pending actual integrated iPhone evidence, as requested by the parent.

## 2026-11-07 — bounded refinement after independent native review

The latest implementation supersedes the original feet/emotion descriptions above. Inputs were `docs/reports/experience-critique-v2.md`, all seven relevant native home/practice screenshots in `artifacts/v2/review-round1/light`, and the six native movie-extracted frames at 1/10/19 seconds in `artifacts/v2-motion/{petal,flow}-video-frames`. I inspected these images, **not continuous playback** of the associated 20-second MOV files. Thus this review can judge composition and sampled form differences, not continuity, comfort, frame pacing or hardware performance.

Changes made as one bounded material batch:

- **Feet:** replaced ten regularly spaced crossing strips with six individually composed membranes. One broad near bowl carries the low horizontal composition; two unequal side surfaces support it, while three shorter rear faces use reduced presence and much quieter lip/reflection detail. Positions, widths, tilt, curvature and depth no longer derive from a regular row increment. This removes the five equally prominent parallel white/dark lips rather than simply adding layers or increasing saturation.
- **Hands:** retained the geometry and cupped-contact mechanism. Only rear-layer presence and lip/reflection strength decline with depth, making the two main near faces more readable and reducing repeated nested outlines.
- **Emotion:** replaced three similarly weighted ring seams with one spatially interrupted foreground aqueous overlap. A narrow local light lip, a wider shade on its far side and a broader transmitted transition on the near side establish which face sits forward. Blue and apricot rear volumes retain softer boundaries. The general palette and saturation were not raised. A native component proof exposed an empty-background normalization boundary; an aqueous transmission floor removed it before this batch was released.
- **Home:** coordinated with the UI lead's actual ~402×674pt field bounds. Only feet invitation centre moves from `.76h` to `.62h`, bringing its useful upper/side surface into the CTA's right/lower region while keeping the main support above the selector. Its existing top mask, global scale and all other families' composition stay unchanged. Parent UI overlays and actual text contrast still require native confirmation.
- **Preserved:** breath geometry/material, sound and sight shaders, all timeline/gating APIs, decorative accessibility semantics, phase reduction and premultiplied output.

Evidence is durable at `artifacts/field-v2-proof/refinement/`, with labelled before/after panels, raw light/dark components, sampled phases 0/10/19, feet invitation framing, exact before/after source hashes and harness sources. These are **Mac components**, not rebranded iPhone captures. Fresh same-harness comparisons for breath/sound/sight in both themes show zero RGB pixel difference. Scoped iOS 17 Swift typecheck and iOS simulator Metal compilation pass. The updated actual GPU numerical audit covers **168 cases / 688,128 pixels; zero invalid or non-premultiplied values; max alpha 0.8198242**.

Production changes are limited to `PresenceField.swift` and `PresenceLight.metal`; adapter, UI pages, core, clocks, project and Simulator are unchanged in this refinement. Source is ready for parent-owned integrated screenshots and actual continuous movies. Further material changes are deferred until that evidence identifies a concrete remaining defect; sampled proofs and compilation are not an artistic or runtime acceptance claim.
