# Native UI implementation

Implemented under App/UI and App/State only. RootView(model:) and observable AppModel match docs/contracts.md. Three native NavigationStack tabs, optional one-screen onboarding, editorial practice list, immersive full-screen practice, native source/detail sheets, appearance/haptics settings, local favorites/history/reset, widget guide and companion controls are complete.

## Visual implementation
Adaptive paper/ink/moss palette, semantic SF/serif text, native navigation and forms. Original Canvas mathematics for each family: meeting contours, grounding bands, separated sound arcs, light aperture, nonperiodically drifting flow, and coexisting closed paths. No downloaded/copied illustration, audio, gradients or externally loaded fonts. Decorative motion runs at 15fps, pauses outside active scene, and is static under Reduce Motion. Artwork is hidden from accessibility. Text scales using semantic Dynamic Type; content scrolls and bottom practice controls remain safe-area inset.

## Timing and persistence
PracticeClock is Foundation-only, driven by injected monotonic uptime. PracticeSession ticks at 200ms, accumulates only active/unpaused time, pauses on any inactive/background transition and requires manual resume. Opening sources pauses. Steps derive from elapsed active duration. Completion is true only when full duration has elapsed. Closing/early end saves once if >=1 second; zero-time records omitted. Records appear newest first (store keeps insertion order). Favorites and preferences persist immediately. Reset also requests ending companion.

Test-first timing check: executable Tests/StateTests/PracticeClockChecks.swift (initially drafted under /tmp) initially failed because PracticeClock did not exist; after implementation it passed active elapsed, pause exclusion, duplicate resume idempotence and completion clamp. Command: `swiftc Tests/StateTests/PracticeClockChecks.swift App/State/PracticeClock.swift -o /tmp/mindful-session-tests && /tmp/mindful-session-tests`. The durable standalone harness is under Tests/StateTests; root owns XCTest integration.

## Accessibility and tests
- onboarding.start / onboarding.skip
- tab.now / tab.library / tab.settings (native tab labels 此刻 / 练习 / 设置)
- home.start / home.companion / home.widgetGuide
- library.family; library.family.all; library.family.<hands|feet|sound|sight|breath|emotion>; library.favorites
- practice.<practiceID>
- session.title; session.instruction; session.progress (integer elapsed seconds accessibilityValue)
- session.pause (label toggles 暂停一下 / 继续这一刻); session.end; session.close; session.completed; session.done
- session.favorite (value 已收藏 / 未收藏); session.evidence; session.sources
- sheet.done
- settings.appearance / settings.haptics / settings.widgetGuide / settings.companion / settings.evidence / settings.privacy / settings.history / settings.clearHistory / settings.reset
- companion.start / companion.end / companion.status / companion.error
- guide.widget / guide.evidence / guide.privacy; evidence.scope; privacy.local; widgetGuide.instructions

## Validation boundaries
Foundation timing executable passed. Integrated Xcode build and simulator screenshots are owned by root; this report does not claim simulator or physical-device validation. First generic build attempt found project schema had not yet been regenerated, then root took build ownership. Physical touch, haptics, widget placement and real Live Activity behavior still require device validation. Source URLs open externally only after explicit Link tap. Onboarding requires neither widget setup nor signing.
