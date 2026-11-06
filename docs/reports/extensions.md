# WidgetKit / ActivityKit implementation

## Delivered

- `Shared/Activity/MindfulnessAttributes.swift` is compiled into app and extension with the contracted invitation/practice state and immutable session/start/end attributes.
- `Widgets/NowMindfulWidgets.swift` is the extension entry point: a real `WidgetBundle`, static accessory rectangular/inline widget, and real `ActivityConfiguration` with lock-screen, compact leading/trailing, minimal and expanded Dynamic Island regions.
- Static widget loads its own bundled catalog, falls back to a usable practice on loading failure, and uses `PracticeSchedule` for civil-calendar 00/06/12/18 timeline entries. System refresh remains discretionary. It has no dependency on Live Activity state or shared defaults.
- Every widget/Live Activity tap deep-links to the exact presented practice via `AppRoute.practice(id).url`.
- `App/Services/CompanionService.swift` implements the exact observable API. Start is foreground/user initiated, requests local activity with `pushType: nil`, and ends after eight hours. Start never renews an existing session. A FIFO async operation gate serializes start/end/refresh across ActivityKit awaits, so duplicate starts are prevented and an end/reset request is not lost during reconciliation. Refresh recovers an unexpired existing session, removes duplicates/expired activities and observes system dismissal. A cancellable expiry task plus foreground refresh enforce expiration when app execution is available.
- `Shared/Core/CompanionSessionPolicy.swift` isolates eight-hour and recovery-selection rules; `Tests/CoreTests/CompanionSessionPolicyTests.swift` checks exact expiry, terminated-session filtering, deterministic duplicate recovery, empty recovery and eight-hour duration.
- Colors adapt for light/dark lock screens, Always On reduces luminance, and all extension surfaces are static (Reduce Motion requires no separate animated path). Dynamic Island uses a leaf and short text; no countdown, streak, alert, audio, automatic renewal, push token, notification permission, or App Group.

## Integration

Root app Info.plist must include `NSSupportsLiveActivities=true`; extension point is `com.apple.widgetkit-extension`. Both targets compile Shared/Core + Shared/Activity directly; only the app compiles App/Services. Both bundle JSON resources. No entitlement additions are needed for this local-only design.

## Verification at 2026-11-06

- Policy test source preceded implementation and initially failed on missing policy/snapshot symbols.
- `swift test --filter CompanionSessionPolicyTests`: 4 tests passed, zero failures.
- Direct `xcrun swiftc -typecheck` against installed iPhoneSimulator27.2 SDK targeting iOS17 succeeded for Shared/Core, Shared/Activity and App/Services.
- Direct `xcrun swiftc -typecheck` against the installed simulator SDK targeting iOS17 also succeeded for Shared/Core, Shared/Activity and Widgets, including both accessory previews and all four Live Activity previews.
- Simulator runtimes were not yet installed at this checkpoint (`simctl list runtimes` empty). Native build/simulator surface verification remains pending integration. No physical-device verification has occurred. Xcode previews for both static accessory families plus Live Activity lock-screen, compact, minimal and expanded presentations are included.

## Deliberate limits

WidgetKit and ActivityKit decide placement, refresh and visibility. Users add widgets manually and may dismiss/disable Live Activities. Foreground expiry handles overdue activities after suspension; `staleDate` also changes the extension's invitation to an ended state if it remains visible. There is no permanent island occupancy, per-unlock update or guaranteed background execution promise.
