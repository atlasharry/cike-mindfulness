# Living motion implementation plan

> Execute within the user's explicit full-motion redesign authorization; source ownership is separated across the active team.

**Goal:** visible continuous life in every exercise, immediate tactile UI response, and optional synchronized breath haptics without restoring task timing.

**Architecture:** PresenceField owns bounded geometric/shader motion and reports displayed breath reversals. Native controls own short transitions; PracticeView gates a caller-driven haptic service. Existing untimed session, routing and system-surface lifecycle remain intact.

**Stack:** native SwiftUI, Canvas, Metal, CoreHaptics; iOS17 minimum.

- [x] Inspect current source, attachment, actual preview preferences and motion; old27–153s low-amplitude cycles explain weak perceptibility.
- [x] Rebuild family kinematics and wake, add pure PresenceRhythm with boundary tests. Files: PresenceField.swift, PresenceLight.metal, PresenceRhythm.swift, new rhythm tests.
- [x] Add independent default-off breathingHapticsEnabled migration and caller-driven BreathHapticFeedback; preserve entry feedback. Files: LocalStore.swift, SettingsView.swift, BreathHapticFeedback.swift, migration tests.
- [x] Implement fast press/selection/handoff/filter/entry controls; wire actual phase callbacks and immediate haptic stopping. Files: RootView.swift, PracticeView.swift, Theme.swift, LibraryView.swift.
- [x] Generate project once files settle, increment build, compile native App/Widget/Metal and targeted tests.
- [x] Check native video at full phone scale: movement apparent within1s, clear family change and entry, all6families alive over20s. Check actual stationary frames under the existing gates; no force-active test hook.
- [x] Review independently, fix only observed issues, then install the new build on the user's preview without clearing normal data. Refresh current delivery and disclose physical-haptics limit.

For runtime compatibility use the established APIs `PresenceField(..., onBreathPhase: ((Bool) -> Void)? = nil)`, `BreathHapticFeedback.play(opening:)` and `stop()`. The root integrates after each owner reports readiness. A prior test count or old screenshot is not evidence for the new motion quality.
