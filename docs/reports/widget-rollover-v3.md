# Real-time static-widget rollover observation — Release 1.0.0 (3)

**Observed:** the normal rectangular widget changed from the expected pre06 invitation to the expected post06 invitation between05:56:11 and06:04:02 Asia/Shanghai on2026-11-07. This is one real-time calendar-transition observation; it does not establish an exact06:00 refresh or promise future WidgetKit timing.

## Scope and safeguards

Assigned preview simulator only: `0165D584-9827-4E54-BF93-2B3C434C3EA8`. No QA17, SE, or soak818 device actions. The installed app remains terminated. No target-app proxy, install/relaunch, widget reconfiguration/reload/tap, clock/timezone change or activity start/end is used.

The frozen no-AUT observer is reused **without modification** from `artifacts/soak-observer-probe`; it only presses Home, inspects SpringBoard, reveals Notification Center using a public downward swipe, captures native trees/screenshots and returns Home. Running it installs/launches its separate observer runner, so this is a read-only observation of the target app/widget with ordinary system navigation, not zero device interaction.

Source and generated xctestrun hashes are preserved in `artifacts/widget-rollover-v3/frozen-observer-sha256.txt`. Separate result paths avoid changing root's observer proof or critical future soak results.

## Identity and expected content

Initial public `simctl appinfo` confirms bundle `com.local.cikemindfulness`, version `1.0.0`, build `3`; full installed path is recorded in `initial-appinfo.plist`. The installed extension's practices/sources JSON match `Shared/Resources` byte for byte. Resource/source/Info.plist hashes and installed bundle paths are in `source-bundle-identity.json`.

Expectations were derived by compiling the actual `Shared/Core/Models.swift`, `PracticeCatalog.swift` and `PracticeSchedule.swift` together with `artifacts/widget-rollover-v3/ExpectedRollover.swift`, then loading the actual JSON files. This calls the real core APIs with explicit Gregorian calendar, locale `zh_CN`, timezone **Asia/Shanghai**, and explicit before/boundary/after dates. It does not use a separately reimplemented scheduler. Source and full machine output are preserved.

`expected.json` records day-from-core-reference `20764`, normalized day index `10`, catalog count `18` and the actual returned timeline:

| Local period | Core catalog index | Practice | Expected visible invitation |
|---|---:|---|---|
| 2026-11-07 00:00–05:59:59 +08:00 | 4 | `feet-pressure` | 留意两边不同的触感 |
| From 2026-11-07 06:00:00 +08:00 | 5 | `feet-shift` | 感受一次轻微的变化 |

The real `PracticeSchedule.moments(from:05:55,days:1,...)` output explicitly includes the new entry at `2026-11-07 06:00:00 +08:00` (`2026-11-06T22:00:00Z`).

## Native observations

| Observation | Actual tree timestamp (Asia/Shanghai) | Result |
|---|---|---|
| Initial availability | 2026-11-07 05:17:11 | Normal rectangular system host present; visible text 留意两边不同的触感 matches expected pre06 entry. |
| Before boundary | **2026-11-07 05:56:11** | Normal rectangular host shows **留意两边不同的触感** (`feet-pressure`), matching actual core expectation. |
| After boundary | **2026-11-07 06:04:02** | Same normal rectangular host shows **感受一次轻微的变化** (`feet-shift`), matching the post06 core entry. |

Initial proof: `initial-presence.xcresult` passed; native image `initial-attachments/F28C6D49-EE02-4A5A-9E5A-C0832F160942.png` was inspected. It shows the ordinary clock/wallpaper and widget, with no editing controls/gallery. Native tree `AF2EE88A-FE65-4207-BC43-56CABDF9003C.txt` identifies `com.local.cikemindfulness.widgets:MindfulInvitation`, frame `{30,681,162,72}`, and its actual invitation. Its UTC attachment timestamp is `2026-11-06T21:17:11Z`.

Initial, before-boundary and after-boundary public launchctl snapshots all contain no NowMindful/cikemindfulness process. These snapshots are supporting evidence rather than a continuous lifecycle trace; the observer's lack of an application proxy/dependency is the stronger operational safeguard.

## Final evidence and preservation

All three uses of the frozen observer (initial availability, before, after) passed. Before/after result bundles: `before-0600.xcresult`, `after-0600.xcresult`. Their attachment manifests preserve original timestamps and native trees. Both final native screenshots were visually inspected: clock/wallpaper and the ordinary rectangular widget are present; there is no editor/gallery. The real host identifier and frame remain `com.local.cikemindfulness.widgets:MindfulInvitation`, `{30,681,162,72}`.

- Clean before capture: `artifacts/widget-rollover-v3/before-055611.png`.
- Clean after capture: `artifacts/widget-rollover-v3/after-060402.png`.
- Before tree: `before-attachments/96AB6D0C-04A8-4673-9A97-82D16A4864A6.txt`, UTC timestamp `2026-11-06T21:56:11Z`.
- After tree: `after-attachments/48D25D57-6BA8-4E32-BC83-4E3BFDE9AE42.txt`, UTC timestamp `2026-11-06T22:04:02Z`.
- Machine comparison: `artifacts/widget-rollover-v3/comparison.json`.

`comparison.json` confirms both expected texts in their actual normal hosts, the observer source/xctestrun hashes unchanged, all ten recorded source/resource/installed-identity files unchanged, and no target process in all four snapshots. The installed app remains `com.local.cikemindfulness`, Release1.0.0(3), with the same app bundle path. No new app/history record was created by a widget tap: no tap was performed.

## Interpretation boundary

This demonstrates one expected real-time system-selected static-widget scheduled-content transition while no target-app relaunch or forced widget reload was performed. Exact06:00 switching, the precise transition instant within the observed interval, all future boundaries, guaranteed background scheduling, per-unlock refresh and physical-device behavior are not established.

The expected change was already visible by06:04:02; no later observation was needed or taken. Preview0165 was released after this bounded observation. No other simulator, activity lifecycle, clock/timezone, source or frozen-observer configuration was changed. No commits.
