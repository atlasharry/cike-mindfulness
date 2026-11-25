# Release performance and foreground-stability observations

**Both approved native probes passed with valid resource coverage.** The optimized Release 1.0.0 (2) build remained unchanged. The 60-minute native phase ran for **3,608.77 seconds**, retained the same invitation, continued moving at all five artwork checkpoints, and created exactly one opened visit. Both wrappers exited 0 with `native_protocol_valid`, `resource_evidence_valid` and `performance_evidence_valid` true, `errors=[]`, and no changes to the 43-file source manifest. QA17 was released after cleanup at **04:11:42 CST on 2026-11-07**. No production tuning was introduced and no phone-energy or leak-proof claim is made.

Prepared files:

- `Tests/ManualPerformanceTests/PracticePerformanceTests.swift`
- `scripts/performance-probe.py`
- Local preparation checks in `artifacts/performance-v2/preparation-checks.py`

Only these test/tool/report artifacts were created. Production app code is unchanged.


## Observed short-profile result

Run: `artifacts/performance-v2/profile-final/`, optimized Release 1.0.0 (2), QA iPhone 16 Pro on iOS 27.2. The exact installed executable and Metal library matched the supplied build. All 43 frozen source hashes remained unchanged. Native protocol, resource coverage and combined performance-evidence validity are true; xcodebuild exited 0 and the wrapper recorded no errors. The native one-visit history screenshot and frozen artwork frames were inspected.

| Trimmed native window | Counter points / accepted CPU intervals | Median host one-core CPU | Median app RSS |
| --- | ---: | ---: | ---: |
| Moving 1 | 7 / 6 | 15.42% | 383.78 MiB |
| Frozen | 4 / 3 | 0.00% | 395.39 MiB |
| Moving 2 | 7 / 6 | 13.75% | 395.98 MiB |

Counter/edge gaps are at most about 15.22 seconds; foreground observation gaps are at most about 5.01 seconds, with no observed nonforeground state. Preflight actual movement changed 2,085,394 channels. The outside-window frozen-validation pair changed **zero channels**. The postflight moving check and one-opened-visit check passed. These are host-process measurements under native-test instrumentation, not phone CPU/GPU utilization, battery estimates or a leak finding.

### Useful Time Profiler data exists

The attached trace targets only PID 93285 at its verified QA app-container executable path. It covers 02:54:01–02:59:39 CST. Instruments reported one table without a known input source, so availability was not inferred from the `.trace` directory alone. The populated `time-profile` table was exported and inspected: the two trimmed moving windows contain **16,478 and 14,875 Running samples**, versus **1** in the frozen window.

Sampled active work includes MetalSerializer, RenderBox, SwiftUICore, AttributeGraph and kernel/runtime work. App stacks include `MembraneField.draw(family:in:)` and its Canvas drawing closure in approximately 4–5% of the active-window samples (inclusive counts, not additive costs). This is consistent with the intended drawing/framework path becoming quiet when frozen. It does not identify an actionable production defect, measure GPU time, or establish the source of the earlier encoded-video gaps. No code tuning or further tracing has been introduced.

Details are preserved in `resource-summary.json`, `trace-summary.json`, `time-profile.xml`, `trace-toc.xml`, the full `.trace`, native attachments and `status.json`. Time Profiler weights are statistical sample weights, not literal CPU execution durations. Inclusive stack counts overlap.

## Observed sixty-minute foreground stay

Run: `artifacts/performance-v2/longstay-final/`, same frozen Release build/source and QA device, verified PID **99217** throughout. Native phase start was **03:11:13.716 CST**; the final artwork pair and phase end occurred at **04:11:22.503**, for **3,608.77 real monotonic seconds**. Exactly one opened history row was verified at 04:11:32.581, and cleanup/status finalization completed at 04:11:42.210.

There were **239 host-process counter samples** and **788 sampled public foreground-state observations**, with no observed nonforeground state, PID replacement, crash or native assertion failure. All four native-timestamp-anchored quarters satisfy the predeclared coverage rules. Counter/edge gaps were at most **15.272 seconds**; foreground observation gaps were at most **5.011 seconds**. No profiler or movie recording ran during this stay.

| Trimmed quarter | Counter points | Quiet CPU intervals | Median host one-core CPU | Median app RSS |
| --- | ---: | ---: | ---: | ---: |
| 0–15 min | 58 | 38 | 13.93% | 397.33 MiB |
| 15–30 min | 58 | 37 | 13.85% | 396.25 MiB |
| 30–45 min | 59 | 34 | 14.33% | 396.27 MiB |
| 45–60 min | 59 | 33 | 14.21% | 388.98 MiB |

The corresponding accepted counter-interval counts before heavy-check exclusions are 57, 57, 58 and 58. Qualified-window RSS ranged from **388.88 to 397.41 MiB**. A post-run descriptive comparison of minutes 5–15 versus minutes 50–60 gives RSS medians **397.33 versus 388.98 MiB** (−8.34 MiB). No sustained upward RSS trend was observed in this hour; that does **not** establish absence of all leaks or predict physical-device footprint, battery or thermals.

| Native artwork checkpoint | Changed channels in the artwork-only pair |
| --- | ---: |
| Entry | 1,994,493 |
| 15 min | 2,051,721 |
| 30 min | 1,765,921 |
| 45 min | 1,944,535 |
| 60 min | 2,040,521 |

These are actual screenshot pairs separated by two real seconds, cropped below invitation text and above footer controls; the image region is `(60,1022,1086,1246)` in x/y/width/height coordinates. The native test verified the same anchor/support at minute-level checks and checkpoints, with no legacy progress/pause/completion controls. The final 60-minute image and the one-opened-visit history image were visually inspected.

[Native entry / hour endpoint / manually opened history contact sheet](/Users/bytedance/Desktop/正念/artifacts/performance-v2/longstay-final/native-one-hour-contact.jpg). The history panel was opened by the test **after** the app's direct exit, not presented as an automatic completion screen.

Raw evidence includes `events.jsonl`, `resources.jsonl`, `resource-summary.json`, `observations-summary.json`, eleven native PNG attachments, `Results.xcresult`, runtime-binary provenance and `status.json`. `analyze-observations.py` reproduces the descriptive settled-window summary and contact sheet.

### Host context and interpretation limits

Root reported a separate ordinary UI-regression run on **preview0165** around the beginning of the stay. Its exact concurrency interval was not measured by this probe; `host-context.json` preserves that qualification. Samples here are restricted to QA's exact app PID/path, but this was not an exclusive-host thermal/benchmark experiment. Public `app.state` observations also do not continuously prove every SwiftUI scene-activity transition between samples. The bounded result is stable observed behavior and usable host-process resource evidence, not certified phone FPS, smoothness, battery life, GPU cost or leak absence.

### Frozen build identity

Root's handoff used `build/PerformanceDerivedData/Build/Products/NowMindfulManualPerformance_iphonesimulator27.2-arm64-x86_64.xctestrun` and `artifacts/performance-v2/final-runtime-source.json`. Each run retains the copied run specification, source-before/after hashes, prebuilt bundle inventory and installed executable/Metal hash checks. Both changed-file lists are empty. Checkpoint **a5cf45b** preserves this runtime content; the manifest's earlier `git_head` is capture chronology, not a claim that the later commit changed runtime bytes. No source/build/simulator settings were altered by the probes.

## Approved protocols

### Short profile

One ordinary Home → breath → entry visit. A native artwork pair confirms actual movement before profiling. After a 30-second warm-up, measured phases are:

1. Moving: 120 real seconds.
2. User freeze through the shipped menu: 60 real seconds.
3. User continue through the shipped menu: 120 real seconds.

The native test logs the actual start/end timestamp of every phase; menu/settling time is outside the phase windows. After the freeze action settles, a foreground-confirmed artwork pair must have exactly zero changed channels before the timed 60-second frozen phase starts. The moving preflight/postflight and frozen-validation pairs are all outside measured phases. There are no screenshots, movies or repeated AX-tree/cue queries inside the quiet phases. Lightweight public `app.state` is sampled and timestamped approximately every five seconds during waits, including warm-up; an observed nonforeground state aborts the probe. Cue and one-visit checks follow.

The host wrapper requests **Time Profiler for the exact app PID**, resolved from the assigned simulator's app-container executable path. It verifies the installed executable/debug dylib/Metal library against the supplied prebuilt app before attaching. It never profiles all processes and does not use `--no-prompt` or grant permissions. If the profiler cannot attach or lacks permission, public `ps` sampling continues and profiling availability remains explicitly qualified. A trace directory alone is never called proof of useful profiling data.

The questions are concrete: which app/SwiftUI/Canvas/rendering-framework CPU stacks dominate active phases, how they differ from the frozen phase, and whether the earlier recording gaps justify a separate short Animation Hitches trace. No separate Animation Hitches run is implemented or automatically scheduled.

### Sixty-minute foreground stay

One ordinary Home → breath → entry visit, with no application clock acceleration or production instrumentation. The native harness:

- Keeps the same app process, anchor and support text. Public foreground state is sampled approximately every five seconds during waits; heavier cue/exit checks remain once per minute.
- Captures artwork-only pairs at approximately 0, 15, 30, 45 and 60 minutes, two real seconds apart.
- Requires actual pixel changes at those checkpoints and preserves screenshots/ROI/changed-channel events.
- Exits using the shipped immediate-exit control and then verifies exactly one opened history row.

The wrapper samples the exact host app process every 15 seconds: cumulative process CPU time, public `ps` CPU estimate, resident size and process elapsed time. It refuses to follow a replaced/restarted PID. The long stay runs without video recording or Instruments, keeping those measurement loads out of the resource-growth observation.

Check/capture events are timestamped, and intervals overlapping them (with a two-second margin) are excluded from the quiet-CPU summaries. Foreground observations are samples only: neither the gaps between them nor every SwiftUI scene-activity transition is continuously verified. Useful outputs are raw RSS/CPU timelines, first/last settled-window comparisons and any sustained trend; RSS growth alone is not called a leak. If the host/scene becomes inactive, a failed movement interval needs lifecycle investigation rather than bypassing the activity guards.

## Opt-in, deadlines and side-effect boundaries

Both native methods require all of these test-runner environment values:

- `MINDFUL_PERF_OPT_IN=1`
- Matching `MINDFUL_PERF_MODE`: `profile` or `longstay`
- Exact approved `MINDFUL_PERF_DURATION_SECONDS`: `300` or `3600`
- A finite `MINDFUL_PERF_DEADLINE_EPOCH` supplied for the current run, allowing measurement, setup and cleanup to finish before that time.

Missing/mismatched values skip before app launch. Native teardown checks `launchedApp`; a skipped test does not explicitly launch or terminate an existing app. The wrapper refuses missing opt-in before any subprocess/device action.

The wrapper also:

- Uses the iPhone simulator explicitly selected with `--device`. It checks the hardware type, availability and booted state before launching the test.
- Requires Reduce Motion OFF and a standard text size so the artwork is present. An absent Reduce Motion preference uses the system default of OFF and is recorded as `reduce_motion_defaulted`. Other preference-read failures abort the run. Device checks read settings, and native preflight confirms that the artwork moves.
- Requires a final-source hash manifest and rejects any mismatch before launch.
- Requires a prebuilt manual `.xctestrun`; it never edits the project or builds the app.
- Writes a **copy** of the run specification, retains only `ManualPerformanceTests`, and resolves `__TESTROOT__` to the original build directory before moving the file.
- Sets explicit native per-test default and maximum execution allowances: **570 seconds for profile**, **3,840 seconds for long stay**, via both the copied run specification and xcodebuild flags. The hour-long case cannot silently inherit a 600-second timeout.
- Requires enough measurement, setup and cleanup time before the explicit `--latest-end` for this run. Emergency cleanup begins 120 seconds before that deadline. Native waits also enforce it and are interruptible in short increments.
- Cleans up only an app it observed launching, and only if its current PID/executable still matches that launched process. It does not terminate a replacement process or act on a skipped run.

The normal acceptance scheme must not include these manual tests. Even if invoked accidentally, the native opt-in guards prevent the hour-long wait.

## Root integration contract

Root added the isolated UI-test target **`ManualPerformanceTests`**, sourcing `Tests/ManualPerformanceTests/`, dependent on `NowMindful`, with `TEST_TARGET_NAME=NowMindful`, and the isolated `NowMindfulManualPerformance` scheme. This task did not edit the main project.

After the final source freeze and target build, produce a fresh source manifest in the existing `{ "files": { "relative/path": { "sha256": "…" } } }` format. Do not reuse a pre-integration manifest whose project/config source hashes no longer match. The wrapper separately records the native harness and wrapper source hashes plus prebuilt/installed binary identities.

These are invocation templates; the actual handed-off Release run specification and manifest are recorded in each run directory. Each output directory must be new.

```bash
python3 scripts/performance-probe.py \
  --opt-in --mode profile --duration 300 \
  --device BOOTED_IPHONE_UUID \
  --xctestrun PATH_TO_PREBUILT_MANUAL_XCTESTRUN \
  --source-manifest PATH_TO_FINAL_SOURCE_MANIFEST \
  --output artifacts/performance-v2/profile-RUN_ID \
  --latest-end "$RUN_LATEST_END"

python3 scripts/performance-probe.py \
  --opt-in --mode longstay --duration 3600 \
  --device BOOTED_IPHONE_UUID \
  --xctestrun PATH_TO_PREBUILT_MANUAL_XCTESTRUN \
  --source-manifest PATH_TO_FINAL_SOURCE_MANIFEST \
  --output artifacts/performance-v2/longstay-RUN_ID \
  --latest-end "$RUN_LATEST_END"
```

Set `RUN_LATEST_END` to the chosen end time in ISO 8601 format with a timezone offset. The wrapper requires more than 570 seconds remaining for `profile` and more than 3,840 seconds for `longstay`. The original November 7 cutoff applies to the historical runs recorded above. Future runs use their supplied end time.

Adding `--plan-only` validates local inputs and prints the resolved plan without device commands, output creation, launch or profiling. It still requires explicit opt-in/duration and a valid deadline.

## Expected evidence per actual run

- Plan, device preconditions, source-before/after hashes, prebuilt and installed-binary provenance.
- Native phase/check events with wall-clock and monotonic timestamps.
- `Results.xcresult`, native screenshot attachments and complete xcodebuild log.
- `resources.jsonl`, accepted/rejected cumulative-CPU intervals and per-native-window RSS summaries. CPU deltas are expressed as one **Mac-host CPU-core equivalent**, not iPhone CPU/GPU utilization or battery drain.
- Short profile only: exact trace command/PID/path, `.trace` when available, trace log/status and exported table of contents. Call-tree interpretation still requires inspecting useful trace samples.
- `status.json` separately records `native_protocol_valid`, `resource_evidence_valid`, `performance_evidence_valid`, profiler status and cleanup/execution errors. A passed native test cannot make empty or sparse counters a complete performance observation. CLI success requires native validity, adequate resource coverage and no errors; profiler permission/attachment availability remains separate.

Cleanup stages catch and record failures independently, including command `TimeoutExpired` and `OSError`. Signal handlers are restored in an inner `finally`; source hashes, resource summary, trace status and final status are each attempted even if another cleanup/provenance/write stage fails. An app already absent is distinguished from a failed lookup/termination command. Exact original PID/path restrictions remain in force; a failure never widens termination to another app or simulator.

### Resource-coverage qualification fixed before execution

Coverage uses **native phase start/end timestamps**, not the wrapper's possibly delayed receipt-time phase labels. Every CPU interval is retained with acceptance/rejection reasons; cross-phase/boundary intervals are rejected for the comparison.

- Counter cadence is 15 seconds. Each native phase is trimmed by five seconds at both edges; samples must be adequately spaced with no interior or edge gap above 22.5 seconds.
- Each window requires at least `max(3, floor(interior seconds / 15) - 1)` counter points and at least one fewer valid CPU intervals wholly inside it. This gives at least three counter points/two CPU intervals for the 60-second frozen phase.
- Foreground-state observations must cover the same windows without an observation/edge gap above ten seconds, and every observed state must be foreground. These tolerances qualify sampled coverage, not continuous scene activity.
- The long stay is qualified separately in all four native-timestamp-anchored 15-minute quarters. Missing native phase endpoints, a short native monotonic duration, a missing/gapped quarter or a PID/counter discontinuity prevents a full observation.
- At least two quiet CPU intervals are required per profile phase; at least twelve per long-stay quarter, after excluding heavy cue/art-check overlaps. Raw counters and excluded intervals remain available.
- The summary reports actual observed counter-span fractions and boundary gaps. RSS statistics come only from the qualified native interiors; raw startup/teardown first/last RSS is not presented as settled resource growth.

Empty/one-point data is unavailable or partial, never valid. Delayed/coalesced native logs cannot relabel post-measurement counters as the missing earlier phases. A trace or passing native XCTest remains a separate evidence dimension.

Both runtime results above are complete and independently qualified from native timestamps and retained raw counters.

## Preparation validation completed

- Python syntax compilation: passed.
- Twenty-six local, subprocess-free checks: passed. In addition to opt-in/duration/deadline/schema guards, they cover empty/single/sparse counters, native-timestamp qualification despite wrong receipt labels, missing/gapped phases and quarters, nonforeground/state-observation gaps, check-overhead exclusion, cleanup timeout/OSError durability, source-read failure, skipped cleanup and replacement-PID refusal.
- At preparation, Swift syntax parsing passed without a native build. Root subsequently completed the Release build-for-testing; both native cases passed as recorded above.
- Read-only template discovery found `Time Profiler`, `SwiftUI` and `Animation Hitches`. The later exact-PID Time Profiler attachment produced populated sample data; no Animation Hitches or SwiftUI-template run has been performed.

There are no physical-device, battery, leak-absence, continuous-smoothness or frame-rate claims from these host/simulator observations.

## Review batch addressed before integration

The four findings in `docs/reports/performance-probe-review.md` were addressed together: five-second sampled foreground evidence with immediate abort on observed nonforeground; a zero-change frozen validation outside the quiet window; explicit native-timestamp resource qualification with separate success flags; and independently guarded cleanup/final-artifact stages. Local checks and Swift syntax parsing were rerun. Independent read-only re-review closed all four findings and independently reran the 26 local checks. Exact harness/wrapper hashes are recorded in `docs/reports/performance-probe-review.md`. Root subsequently built the isolated Release target and assigned the exact artifacts/device. Both completed runtime results are recorded above. No production modification was needed after measurement.
