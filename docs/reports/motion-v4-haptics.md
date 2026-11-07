# Motion v4 optional breath haptics

Implemented scoped changes only:

- `UserPreferences.breathingHapticsEnabled` defaults to `false`. Its missing legacy key decodes as `false` without changing existing onboarding, entry haptics, appearance, favorites, or motion choices. It encodes into the existing preferences namespace; reset restores it to off.
- Settings adds a separate “呼吸节奏触感” toggle (`settings.breathingHaptics`). Copy limits it to breath practice, makes it optional, and says breathing need not follow the visual rhythm. Existing “轻触反馈” setting and behavior are untouched.
- New `@MainActor BreathHapticFeedback` exposes `init()`, `play(opening: Bool)`, and `stop()`. Caller owns preference/family/motion/presentation gating and visual phase boundaries. One call produces one 3.2-second continuous haptic event with a rising/falling intensity curve, a low sharpness parameter, and zero intensity at both edges. It has no loop, timer, countdown, Task, delayed play, or automatic restart.
- Service checks hardware support and active application state. It uses haptic-only playback, mutes audio, and creates no audio events/resources. Unsupported hardware or errors omit feedback. Stop immediately requests player stop and tears down engine state. Foreground loss also calls stop. Reset/interruption callbacks discard the old player/engine on the main queue; a later caller boundary may create a fresh engine, with no catch-up playback.

API checks used Apple's current documentation and local Xcode SDK headers: [playsHapticsOnly](https://developer.apple.com/documentation/corehaptics/chhapticengine/playshapticsonly), [CHHapticParameterCurve](https://developer.apple.com/documentation/corehaptics/chhapticparametercurve), and `CHHapticEngine.h`, `CHHapticParameter.h`, `CHHapticEvent.h` in the installed iPhoneOS SDK. Apple's Markdown documentation was retrieved directly after the web viewer rejected its Markdown content type. The docs and headers confirm haptic-only mode, interpolated parameter curves, synchronous engine start, player immediate stop, and non-main reset/stopped callbacks. They do not establish the perceived feel of this pattern on a particular phone.

Validation on 2026-11-07, about 08:35 Asia/Shanghai:

- TDD: migration/persistence tests were written first. After introducing the API with an unimplemented persisted decode, the persisted-on test failed as expected; implementing `decodeIfPresent(... ) ?? false` made it pass.
- `xcrun swift test`: **38 XCTest cases passed, 0 failures**, including 2 new preference migration/independence/reset cases.
- `xcrun swiftc -typecheck -swift-version 6 -target arm64-apple-ios17.0-simulator -sdk /Applications/Xcode.app/Contents/Developer/Platforms/iPhoneSimulator.platform/Developer/SDKs/iPhoneSimulator.sdk App/Services/BreathHapticFeedback.swift`: **passed**, exit 0.
- `git diff --check` on owned changed files: passed.

Root still owns wiring `play(opening:)` to the actual PresenceField reversal and calling stop whenever its gates close, plus new-source app target membership, integration builds, and visual checks. No project/Practice/PresenceField/Metal/MotionDriver changes made here. The physical phone remains disconnected; no claim is made that this pattern was felt or tuned on hardware. Simulator typechecking and preference tests cannot establish tactile quality or physical onset latency. No commits made.

## Actual renderer callback probe — 2026-11-07 about 10:44 Asia/Shanghai

PASS for the bounded hardware-independent event-plumbing check. Isolated app under `artifacts/motion-v5/phase-probe` compiled the current production `PresenceField.swift`, `PresenceLight.metal`, `PresenceRhythm.swift`, `MotionDriver.swift`, and models directly. Production SHA-256 values were unchanged before/after. The non-production closure recorded real system uptime from the callback; no artificial animation time, synthetic scenePhase, haptic player, or production instrumentation was used.

Clean native lifecycle run on SE simulator `6342493B-31D3-43B1-BE02-FD3EC8180D92`: direct app launch, 10.5 seconds real foreground observation, launch actual iOS Settings to background the probe, then foreground the same probe process and observe another 10.5 seconds. Raw events are `clean-lifecycle-events.ndjson`; `analyze-phase-events.py` passed and wrote `actual-callback-outcome.json`.

- Opening values observed: `false, true, false, true, false` — adjacent closing/opening reversals.
- First callback was 4.010 seconds after the actual active transition; no initial event.
- No callbacks during the 9.007-second actual inactive/background interval.
- First callback after returning was 1.659 seconds after the active transition, followed by intervals 4.000 and 4.000 seconds; no immediate or multiple-boundary catch-up burst.
- Native screenshots confirm the production artwork actually rendered in the probe. This establishes callback plumbing only, and does not establish the felt haptic strength, tactile smoothness, or physical onset latency.

Setup limits are preserved rather than counted as passes: the separate native UI-runner attachment stalled and was canceled; direct native installation/launch succeeded. An earlier probe-only URL pause attempt encountered an OS external-URL confirmation, so neither that attempt nor its modal-blocked lifecycle run is pause evidence. A reboot of SE cleared the modal before the clean actual foreground/background run above. No preview or QA17 interaction. Probe-only app/runner were removed and SE restored to its original Shutdown state; details in `device-restoration.json`. No main production/project edits and no commits.
