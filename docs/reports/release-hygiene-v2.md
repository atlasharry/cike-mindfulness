# V2 test and handoff hygiene audit

Read-only audit on 2026-11-07 during ongoing polish. No product/test/project edits, builds, simulator operations or external calls were made. This report records source findings; concurrently assigned fixes are not treated as verified merely because an owner exists.

## Actionable findings

### P1 — A whole system-scheme run can start and interfere with an eight-hour soak

`project.yml:105–109` includes the entire `Tests/SystemSurfaceTests` directory, and `133–144` tests that complete target without exclusions. The generated shared scheme likewise has one unrestricted SystemSurfaceTests testable. `LongSoakTests.swift:10–12` has no opt-in or destination check before resetting test preferences and launching; `53–54` intentionally terminates without ending the activity. Running the ordinary system scheme can therefore leave an eight-hour Live Activity on whichever destination was selected, despite the class comment saying never to use the ordinary QA/review device. Meanwhile `SystemSurfaceTests.swift:20–31` opens the companion and ends a recovered activity in teardown; `37–39` also ends one before its lifecycle probe. Combining these classes in one run cannot preserve an independent soak reliably.

Bounded fix: move LongSoakTests outside the directory glob into `Tests/ManualLongSoak`, include it only in a separate manual target/scheme, and require explicit opt-in before the test launches anything. Its host runner must require the designated dedicated UDID and `-only-testing:…/LongSoakTests/testStartEightHourSoak`. Ordinary runners must reject that UDID. A test-side opt-in guard should skip before app.launch as defense against direct Xcode invocation. Do not run the whole system target on the protected device to verify this fix; check generated source membership and guard logic first.

The widget placement scenarios also intentionally mutate wallpaper/widget state and have installation preconditions (`SystemSurfaceTests.swift:108–231`, `InlineWidgetTests.swift:20–93`). Keep them as manual system-integration probes with their own opt-in scheme or explicit class selection, rather than treating every simulator's lack of an installed widget as a product regression. Their existing XCTSkip evidence boundaries are useful and should survive the move.

### P2 — Default system tests still assert removed V1 controls and behavior

`MotionRuntimeTests.swift:16–39` taps `session.pause` and requires practice artwork to remain paused after foreground return. Both conflict with the V2 contract; the control is gone, and permitted motion must resume automatically. Its Reduce Motion case again taps the removed control at `127–128`. Because this class is in the unrestricted target, a complete system-scheme run predictably fails against correct V2 behavior.

At first inspection `VisualCaptureTests.swift:44–50` also required removed `session.instruction` and `session.pause` for large type. Root has assigned that file for a current V2 rewrite. Keep this finding open until its new source and native result show anchor/support and immediate exit remain reachable. The transition test file initially contained zoom-specific wording and assumptions; its owner is now adapting it to ordinary covers. That rewrite should be reviewed as current behavior, without certifying or preserving the abandoned zoom gesture as a requirement.

Bounded fix: archive the complete old MotionRuntimeTests outside all active test source globs, for example `docs/archive/test-probes-v1/MotionRuntimeTests.swift`, with a short note linking its historical evidence report. Do not merely hide its failing methods with skippedTestIdentifiers while continuing to present it as current coverage. Retain or port the useful home automatic-foreground-resume case into the active V2 motion class. The V2 lifecycle/Reduce Motion tests already provide the correct replacement for the two incompatible practice cases.

### P2 — The ordinary launch script can overwrite the protected soak installation

`scripts/test-simulator.sh` rejects the protected UDID before any boot/install/test action. `scripts/run-simulator.sh:5,23–29` accepts an arbitrary explicit UDID and proceeds to build, install and launch with no corresponding guard. Passing the dedicated soak UDID to this documented helper can therefore modify the process/install state whose eight-hour lifecycle is being observed.

Bounded fix: reject the protected UDID immediately after destination selection, before boot/build/install/launch. The no-argument auto-selection should also exclude it if its name happens to match. Keep the exceptional soak runner explicit rather than adding an override flag to this ordinary helper.

### P2 — Primary handoff documents still direct the recipient to V1

`README.md:3` advertises 20–60-second practices; `42–43` compiles deleted PracticeClock files, so copying the documented validation sequence fails. Its structure description still calls these timer tests (`54`). `docs/verification.md:8–17` records the older counts, timer completion behavior and pending runtime installation as current, despite later V2 evidence. `docs/iphone-install.md:23` tells a future phone reviewer to resume a practice manually after returning from background, contradicting V2's actual intended behavior.

Bounded fix: rewrite the README around stable untimed cues and the current state/motion checks; update the primary verification record with final source revision, exact commands, durable result paths and explicit pending phone/soak boundaries. Replace the phone criterion with stable content, frozen background graphics, automatic permitted foreground motion and immediate one-action exit. Preserve historical reports under their dates rather than rewriting them as current proof. Installation/signing policy links were not revalidated in this offline audit.

### P3 — Version and evidence metadata have avoidable drift

`project.yml:15–16` declares marketing version 1.0.0/build1, but both committed Info plists hardcode 1.0/build1 (`Config/App-Info.plist:23–24,36–37`; `Config/Widget-Info.plist:23–26`). Updating the build settings alone will not update these literal values. App and extension match each other today, so this is not a current installation failure.

Bounded fix: make both plist version fields use `$(MARKETING_VERSION)` / `$(CURRENT_PROJECT_VERSION)` and preserve that choice through the XcodeGen source configuration. Do not invent a v2 public release number merely from this redesign's internal name. Final bundle inspection should check app and embedded extension have matching intended values.

`scripts/test-simulator.sh:76–78` hashes App/Shared/Widgets/Tests/scripts and the pbxproj, but omits Config plists and shared schemes. A before/after manifest therefore cannot establish that every native build input remained unchanged. Add Config and the generated shared schemes; include Package.swift when reporting package checks. Existing manifests still provide useful evidence for the paths they actually contain.

## Recommended active structure

Make the grouping explicit in project.yml and regenerate the committed project/schemes once source moves are settled:

| Group | Default scope | Durable purpose |
| --- | --- | --- |
| `Tests/CoreTests` + content validation | Ordinary local checks | Codable migration, exact catalog IDs, anchor/support integrity, legacy preservation, routes, civil scheduler and companion retention policy. |
| `Tests/StateTests` | Documented scoped executable commands | Real PracticeSession once-only identity/recording; monotonic MotionDriver phase semantics. |
| `Tests/UITests` / NowMindful | Ordinary native behavioral suite | Stable cues after real 75s, no timed/completion AX, immediate exit, per-visit controls, one opened record, favorites/preferences/clear, cold/warm/nested routes, large type and provenance/privacy. |
| Current V2 motion/craft/capture files | Dedicated opt-in V2 native scheme, fixed supported destinations | Actual petal/continuous-light pixels, freeze/continue, automatic foreground motion, real OS Reduce Motion, ordinary cover continuity, same-ID routing, current six-family/layout evidence. |
| Widget/ActivityKit integration probes | Separate explicit manual system scheme | Real start/recover/end and native widget insertion/opening; report each skipped or unobserved system surface separately. |
| `Tests/ManualLongSoak` | Isolated explicit manual scheme and dedicated runner | Start exactly one system-owned eight-hour observation without neighboring teardown. |
| `docs/archive/test-probes-v1` | No active target membership | Retain old calibrated ROIs, explicit-resume behavior and historical result references. |

For the bounded native motion suite, retain current dynamic art-only regions from UntimedMotionTests rather than V1's fixed 1206px/old-layout crop. Keep positive changed-pixel checks for both material families and exact zero-change freeze/Reduce Motion checks. New feet/hands coverage is already owned by another agent and remains pending its own result. Pixel differences prove motion, not the quality of every transition or hardware energy use; retain the matching native video for visual judgment.

The tests that alter OS Reduce Motion currently intentionally finish with it OFF. Document the QA-device baseline, or restore the captured initial value when making those tests portable. Do not claim a general user's prior OS preference was preserved by these test implementations.

## Runtime privacy and source packaging observations

No third-party runtime dependency was found: Package.swift declares only local targets/resources; the native targets have empty package-product dependency lists; shipped imports are Apple SDK modules. XcodeGen is a development regeneration tool, not a shipped dependency. The main app embeds the widget extension; the pbxproj explicitly includes practices.json and sources.json in both resource phases and the local Metal shader in app sources.

The app's `PrivacyInfo.xcprivacy` is present and included in its resources. It declares no tracking, no collected data, owned UserDefaults access and SystemBootTime use, matching the local-store and monotonic-motion implementation categories. No URLSession/WebKit/network client, notification-permission request, analytics SDK, audio subsystem or remote-push request was found in shipped source. Source links are user-initiated `Link` destinations. These observations support the offline/local implementation claim; they are not a fresh App Store policy certification or a physical-device traffic capture.

Final handoff should use a curated source archive or a final committed Git revision, not a recursive copy of the working directory. During inspection `.build` was approximately207MB, `build`2.8GB, `artifacts`2.7GB and `.tools`18MB; these are already ignored. Include App, Widgets, Shared, Config, Tests, scripts, project.yml, the generated project/shared schemes, Package.swift, current docs and the original assets/privacy manifest. Do not include signing material, simulator data, DerivedData or tool binaries.

At this audit's snapshot the generated project referenced a new untracked TransitionCraftTests.swift. A `git archive HEAD` made then would omit that file and other current changes, so it would not reproduce the reviewed working tree. Settle/commit the intended final source first or package from an explicit manifest that includes required new files. Include a small evidence index pointing to selected durable xcresult/log/video artifacts, with hashes and source revision; giant build directories are not needed to reproduce the source.

## Completion boundary

This report identifies fixes and ownership boundaries only. Root is already coordinating the V2 visual/transition/motion rewrites and plans to archive/isolate the legacy probes after current captures. No listed fix is marked passed here. After the changes settle, inspect regenerated target membership and script guards, then run only the relevant current suite once. Physical-device signing/install, actual haptics, Always On behavior and sustained device performance remain deferred; an eight-hour observation must be reported only after its separate end-state evidence exists.

## Fix disposition — 2026-11-07, after the 02:10 guard run

This follow-up supersedes the initial open status **only for the items expressly closed below**. I read the changed source/configuration and existing evidence without building, running tests, operating a simulator or making external calls. Only this report was edited in the follow-up.

| Initial finding | Disposition | Evidence and remaining boundary |
| --- | --- | --- |
| P1 accidental soak through the ordinary system target | **Closed for default target discovery and unopted test execution.** | LongSoakTests now lives under `Tests/ManualLongSoak`, compiled only by ManualLongSoakTests and selected only by the new NowMindfulManualLongSoak scheme. I independently parsed the generated pbxproj and shared schemes and matched their source/test-target membership against [target-membership.json](../../artifacts/release-hygiene-v2/target-membership.json). No regular target contains LongSoakTests. The test checks explicit `CIKE_ENABLE_EIGHT_HOUR_SOAK=1`, a nonempty configured `CIKE_SOAK_DEVICE`, and equality with actual `SIMULATOR_UDID` before assigning launch arguments or calling app.launch. The configured device must still be chosen deliberately by the operator; the test does not hardcode that configuration value. |
| P2 removed V1 motion behavior discovered by the current target | **Closed for the archived MotionRuntimeTests; current rewritten visual/craft cases remain under QA.** | The old file and its explanatory README are under `docs/archive/test-probes-v1`, outside all active source rules. Generated target inspection confirms MotionRuntimeTests occurs in no source phase. Current VisualCaptureTests no longer references session.instruction or session.pause, and TransitionCraftTests targets ordinary covers. Those source changes alone do not establish native layout, visual quality or execution success; their new results must close that boundary. |
| P2 ordinary launch helper accepts the protected device | **Closed by source guard.** | `scripts/run-simulator.sh` now rejects `81825882-00A2-4735-AD69-4844784DF11D` after destination selection and before boot/status/build/install/launch. The test helper retains its rejection too. This review did not invoke either helper or touch that device. |
| P2 V1 instructions in primary handoff documents | **Obsolete commands and behavior wording corrected; latest evidence-index finalization remains pending.** | README now points to scripts/test-core.sh and describes untimed practice; the phone checklist requires stable text and automatic permitted foreground motion. The prior verification page is archived, and the current page separates baseline results from ongoing polish. The recorded [core-checks-v2.log](../../artifacts/logs/core-checks-v2.log) confirms 36 core tests, 23 content tests and both production-state harness checks passed at 01:30. The index still needs the current visual/transition/material/small-device results and final release state when available. |
| P3 version literals and incomplete source inventories | **Version/configuration drift closed; future native manifests now cover the omitted paths.** | XcodeGen configuration and both generated source plists use MARKETING_VERSION/CURRENT_PROJECT_VERSION substitutions; project build number is 2. I read the actual built app/extension Info plists and independently confirmed both are 1.0.0(2), matching [bundle-metadata.json](../../artifacts/release-hygiene-v2/bundle-metadata.json). The test helper now inventories Config, shared schemes and Package.swift. Earlier manifests retain their original limited coverage; this change does not retroactively complete them. |

The manual-target [build log](../../artifacts/release-hygiene-v2/manual-guard-build.log) ends with **TEST BUILD SUCCEEDED**. The actual unopted execution on the ordinary QA iPhone 16 Pro simulator, not the dedicated soak device, records **one skipped test, zero failures**, in 0.048 seconds: the test exits at its guard with no app.launch event. Its [native log](../../artifacts/release-hygiene-v2/manual-guard-native.log) and [xcresult](../../artifacts/release-hygiene-v2/GuardNotOptedIn.xcresult) support guard behavior only. **This is not a passing eight-hour soak, expiry test or opt-in start-path result.**

Ordinary SystemSurfaceTests still contains intentionally state-changing WidgetKit/ActivityKit probes. Their preconditions and cleanup remain appropriate for explicitly selected integration runs; avoiding a mixed broad run while collecting focused layout/motion evidence remains the operational recommendation. No new requirement to redesign those probes is introduced by closing the soak-discovery defect.

Current native visual/craft rewrites, material refinements, small-device acceptance, final committed/source-package reproducibility, and the eight-hour observation are not closed by this hygiene review. Physical-device verification and iOS 17–26 runtime coverage remain pending. README's Personal Team/seven-day signing statement and the phone guide's existing official links were retained; no current Apple account/signing-policy verification was performed in this offline follow-up. Apple Account credentials and verification codes remain user-entered steps, not agent actions.
