# Watch-inspired native motion — 2026-11-06

Implemented in `App/UI/ContourField.swift`. The user's request for both opening/closing blue-green petals and flowing colored light supersedes the earlier line-only art direction. These are original mathematical forms; no Apple artwork or assets are copied.

## Six related compositions

| Practice | Composition | Motion |
| --- | --- | --- |
| Breath | Fourteen overlapping rounded glass petals, offset in two rings | Petals change their reach, separation, and orientation with two slow, nonmatching waves |
| Hands | Two interleaved cupped fans of five petals | Each cup inclines and opens toward the shared contact area |
| Feet | Broad, low lotus with two fans and a quiet pool below | Petals spread from a stable base, with restrained angular drift |
| Sound | Six broad translucent aurora ribbons | Travelling waves change the silhouette and crossing points; inner light streams move at different rates |
| Sight | Six vertical curtains of light | Columns bend and drift with phase differences, creating changing openings |
| Emotion | Curved currents over three cloud bodies | Each cloud deforms and travels independently; curved ribbons circulate with differing speeds |

The artwork uses aqua, teal, blue, pearl, mint, and a small soft amber component in emotion. Light appearance has enough colored transmission to remain visible against warm paper. Dark appearance strengthens the illuminated interiors and subtle halos. The surrounding paper/ink/moss interface is untouched.

## Implementation boundaries

- Public API remains `ContourField(family: PracticeFamily, animated: Bool = true)`.
- Existing size and layout contracts remain unchanged. All geometry fits the Canvas's centered square; no external layout changes were made.
- One SwiftUI Canvas, at most fourteen petals or six ribbon surfaces; no view per petal, external assets, dependencies, network, or Metal compilation.
- Timeline requests a maximum of 30 updates per second. Actual frame rate and energy use were not profiled on hardware.
- `animated == false`, inactive/background scene, and Reduce Motion pause the timeline. Elapsed animation phase is saved when pausing and reused on resumption, avoiding a reset to frame zero or advancing through time spent paused.
- Reduce Motion retains a complete, richly layered still composition.
- The artwork stays hidden from accessibility and does not intercept taps.
- No pacing labels, inhale/exhale counters, audio, or breath holds. Existing instruction explicitly says the user need not follow the visual rhythm. The slow compound motion is decorative and is not a recommended breathing rate.

## Verification performed by motion subtask

1. macOS 14 Swift SDK typecheck of `Models.swift` plus `ContourField.swift`: passed.
2. iOS 17 simulator-target Swift SDK typecheck with the installed iPhoneSimulator SDK: passed. No iOS 18-only MeshGradient APIs are used.
3. SwiftUI ImageRenderer contact sheet at 270-point artwork size in both light and dark appearance: rendered and visually inspected. All six variants are distinct and remain legible; no visible geometry clipping in these snapshots.
4. Deterministic time contact sheet at 0, 6, and 12 seconds for all six variants: rendered and visually inspected. This establishes changing geometry and flowing surfaces, rather than a static gradient or simple recoloring.

Temporary review artifacts: `/tmp/watch-motion-board.png` and `/tmp/watch-motion-time-board.png`. These are macOS SwiftUI render checks, not iPhone screenshots. Native app build, simulator interaction, pause/reduce-motion checks, screenshots/video, and physical-device performance remain with the integrating task. No concurrent Xcode builds were run and no commits were created.

The integrating task should update `DESIGN.md`'s former contour-line Direction and Motion sections to reflect this user-approved change.
