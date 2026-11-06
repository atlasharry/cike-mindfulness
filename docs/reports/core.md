# Core implementation report

Implemented the contract APIs in `Shared/Core/` and a Swift 6 package that compiles those same sources as `NowMindfulCore`, processes `Shared/Resources`, and excludes `Shared/Activity`. No third-party dependencies, network calls, or unsafe isolation annotations.

- Public Codable/Sendable models and explicit public constructors.
- Throwing bundled/fixture catalog loader validates IDs, unique entries, nonempty fields, 20–60-second durations, 3–4 positive steps, duration totals, concise invitations, HTTP(S) evidence links, source kinds, and linked evidence. Package loading uses `Bundle.module`; native targets use their bundle. `fallback` provides one usable, neutral original practice without a crash.
- Deterministic civil-calendar suggestion and widget moments at 00/06/12/18. The first entry covers the requested current period. `days` includes the current civil day, as approved by root; nonpositive days give no entries. No fixed 24-hour date arithmetic.
- Strict practice/companion/widget-guide URL parsing rejects unknown actions, encoded/extra paths, query/fragment additions, user info, and ports.
- Main-actor namespaced UserDefaults persistence defaults haptics off/system appearance, retains the most recent 100 appended records, ignores repeated UUID appends, recovers corrupt data, and clears only app-owned keys.

Validation at 2026-11-06 18:53 Asia/Shanghai:

- `xcrun swift test`: **23 XCTest cases passed, 0 failures**. Includes 4 companion policy cases owned by extension agent; 19 catalog/schedule/route/storage cases owned by core. Initial API-stub baseline observed 32 expected assertion failures, then behavior implementation passed.
- Bundled resource integration confirms 18 practices, 3 per family, evidence links, and practice URL round trips.
- Calendar tests cover current period/exact boundary, next day/year, leap day, pre-epoch dates, invalid day counts, New York spring/autumn DST, and Havana midnight DST.
- Direct non-package `xcrun swiftc -typecheck -swift-version 6 Shared/Core/*.swift`: passed. This proves shared sources compile without `Bundle.module` or a core-module import in native builds.

Integration notes: `LocalStore` deliberately remains pure Foundation and is not observable. UI AppModel must publish its own state/revision when changing preferences/history. The Xcode app/extension resource target memberships and simulator/device behavior remain root/extension verification tasks. No commits made.
