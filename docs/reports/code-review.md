# Independent code review — 2026-11-06
Snapshot9a26350. Reviewer code_review, read-only. No critical defects. Build passed; runtime UI verification pending.
## Required fixes
1. Important: AppModel.handle(url:) and RootView sibling sheets/fullScreenCover compete on warm routes and first-onboarding routes. Queue route, dismiss current presentation, apply on dismissal completion, preserve interrupted practice. Test warm route while sheet open and first-run onboarding route.
2. Minor: App/PrivacyInfo.xcprivacy needs NSPrivacyAccessedAPICategorySystemBootTime reason35F9.1 for ProcessInfo.systemUptime elapsed timer.
3. Minor: AppModel.now only refreshed on becameActive, so continuously open app crossing00/06/12/18 keeps stale suggestion. Update on civil period boundary while foreground, no notifications.
4. Minor: extension fallback sight-here ID cannot resolve in healthycatalog18. App route should recognize fallback catalog ID and open fallback. Add regression.
## Strengths
Civil-calendar/DST scheduling; monotonic active time; serial ActivityKit operations/recovery; bounded namespaced storage; bundled offline extension data; meaningful core/content tests.
## Remaining evidence
Actual simulator UItests, ActivityKit operations, rendered accessibility and widget host validation. Phone explicitlydeferred.
