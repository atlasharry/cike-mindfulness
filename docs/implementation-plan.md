# 此刻正念 implementation plan
Approved2026-11-06. Five-hour autonomous Mac implementation; physical installation deferred.
## Work units
1. Core agent: Shared/Core, Package.swift, Tests/CoreTests; Foundation models/catalog/schedule/routes/persistence, meaningful tests.
2. Content agent: Shared/Resources/practices.json and sources.json, docs/research.md, content validation.
3. UI agent: App/UI and App/State; three-tab native app, onboarding, practice session, six animations, favorites/history, sources/settings.
4. Extension agent: Shared/Activity, App/Services, Widgets; actual ActivityKit service and lock-screen widget.
5. Root: Xcode project, app entry, assets, build tooling, UI tests, native screenshots, independent review, handoff.
## Acceptance
App and embedded extension build. Core tests for calendar/DST, malformed routes, persistence and content integrity. UI tests for onboarding/practice/favorites/evidence/settings/routes and accessibility. Actual simulator ActivityKit verification; widget layouts via native rendering. Explicitly record simulator limitations. No scheduled alerts or tracking.
## Defaults
System appearance; haptics off. Local periods00:00,06:00,12:00,18:00; deterministic day/period content, not unlock detection. No ReminderSchedule.
## Window
Resumed2026-11-06 18:43 Asia/Shanghai. Runtime download in parallel. Aim to complete inside five hours.
