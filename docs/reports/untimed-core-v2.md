# Untimed core and state v2

Implemented against `docs/specs/v2-contracts.md` on 2026-11-06. No commit, project generation, xcodebuild, simulator interaction or MotionDriver changes were made by this agent.

## Changes

- `Shared/Core/Models.swift`: `Practice` now requires `anchorText` and `supportText`; practice and guidance paragraphs have no duration property. `PracticeStep` contains `text` only. Codable/Hashable/Sendable behavior is retained.
- `Shared/Core/PracticeCatalog.swift`: API and known fallback routing remain intact. Validation checks nonempty anchor/support, 3–4 nonempty guidance paragraphs, stable identifiers, unique IDs, complete source references and safe source URLs. Duration validation is removed. Fallback supplies both required cues, accessible alternatives and an explicit unverified-effect boundary.
- `Shared/Core/LocalStore.swift`: `PracticeRecordKind` distinguishes `legacyTimed` and `opened`. Missing kind decodes to legacyTimed; original UUID, date, integer seconds and either completion boolean survive. Legacy fields are optional and encoded only for legacyTimed. `PracticeRecord.opened(id:practiceID:at:)` produces an opened record with neither measurement field. Same v1 namespaced keys, latest-duplicate recovery, append UUID deduplication and 100-record limit remain unchanged.
- `UserPreferences.motionEnabled` defaults true, including decoding old preferences without that key; all previous preference fields and false motion choice survive persistence.
- `App/State/AppModel.swift`: adds `recordOpened(sessionID:practiceID:at:)`; removes save(elapsed:completed:). `records` remains newest first. Adds stable manual family selection using the first catalog item in that family; civil-boundary refresh does not override that selection. Selection exists only in memory and resets with app data reset. Selecting a family records no history. Existing presentation coordinator, route handling, appearance, favorites, history deletion, companion and suggestion lifecycle APIs remain.
- `App/State/PracticeSession.swift`: new, small observable visit state with fixed sessionID/practice/openedAt; textVisible and motionAllowedByUser default true for each visit. `didPresent(model:)` records once and requests entry feedback through the existing preference-gated `AppModel.haptic()`, independently of repeated appearance/sheet/background events. `dismiss()` is immediate and idempotent local bookkeeping. A dismissed, never-presented session records nothing. No clock, task, timer, elapsed, steps, automatic text change, closing/completion phase or interruption/resume state exists.
- Removed unused `App/State/PracticeClock.swift` and obsolete `Tests/StateTests/PracticeClockChecks.swift`.
- `Package.swift` needed no change: all shared content/persistence behavior is still covered by the existing Foundation package target. New session file will be picked up when root regenerates the native project from its existing App source directory rule.

## Validation

Test-first behavior failures were observed before implementation: legacy records encoded no kind; old preferences encoded no motion default; opened-only JSON failed by requiring durationSeconds. Untimed catalog fixture/fallback checks then failed against the original duration-based model. The old extracted session also failed scoped compilation against the new untimed catalog contract before its replacement.

Final commands:

```bash
swift test
swiftc -swift-version 6 -typecheck Shared/Core/*.swift
swiftc -swift-version 6 -typecheck -target arm64-apple-ios17.0-simulator -sdk "$(xcrun --sdk iphonesimulator --show-sdk-path)" Shared/Core/*.swift Shared/Activity/*.swift App/Services/CompanionService.swift App/State/*.swift
swiftc -swift-version 6 Shared/Core/*.swift App/State/PracticeSession.swift Tests/StateTests/UntimedSessionChecks.swift -o /tmp/untimed-session-checks
/tmp/untimed-session-checks
git diff --check -- Shared/Core App/State Tests/CoreTests Tests/StateTests
```

Results: **36 XCTest tests passed, 0 failures**; strict Swift 6 shared-core and scoped native iOS simulator SDK typechecks passed; actual production PracticeSession executable checks passed; scoped whitespace check passed.

Coverage includes required anchors, valid duration-free encoding, all 18 exact catalog IDs, source integrity, fallback routing, old UUID/date/true-and-false migration, mixed storage round trips, new opened fields omitted, old preference migration, persisted motion=false, UUID deduplication, latest 100 records, history deletion preserving favorites, and retained coordinator/civil-calendar/DST behavior.

The session executable compiles the actual production PracticeSession and LocalStore with a small AppModel recording-boundary stub. It verifies no history before presentation; one visit across repeated presentation callbacks and controls; immutable identity, dates and content; fresh UUID/default controls for another visit; immediate/idempotent dismissal; no record when dismissed before presentation; no recreation of explicitly cleared history by repeated callbacks; absence of stored timed/completion/interruption state, and one entry feedback request per actual presented visit with none on repeat appearances, sheets, dismissal, or a never-presented visit. The entry-feedback assertion was observed failing before adding the guarded call.

## Remaining integration boundaries

- AppModel uses SwiftUI/UIKit and is outside the macOS Foundation package. Its scoped native Swift 6 typecheck passed with real Core/Activity/CompanionService dependencies. Actual modal/sheet lifecycle, stable family rendering and reset behavior need root's integrated native validation. The existing presentation coordinator itself passed its package regressions unchanged.
- The session executable proves state behavior, not SwiftUI view lifetime. UI must retain one PracticeSession for one presented visit, call didPresent after actual presentation, and use native dismiss immediately after session.dismiss().
- The former 70-second automatic-advance boundary now has no corresponding runtime state or timer. An actual native >70-second stable-text check, accessibility semantics and visual motion/Reduce Motion checks remain with root/UI integration.
- Existing civil-boundary home/widget suggestions and the independent eight-hour companion retain their own schedules; they do not drive practice content or completion.
- No physical device, animation, power, haptic, widget placement or ongoing soak result is established by these core checks. The dedicated soak device was not touched.
