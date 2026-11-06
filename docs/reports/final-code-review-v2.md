# Final production code review — V2

2026-11-07. Read-only production review of the current working tree against exact Git HEAD/base `271e7af55d6c2cf6554913bbec63db22363734ba`. The only file written by this review is this report. No build, test execution, project regeneration, simulator action, runtime/script edit, or soak observation was performed.

## Verdict

**Approve the reviewed production changes from a code-review perspective. No actionable Critical, Important, or Minor correctness finding was identified in this bounded diff.** This is not an assertion that every platform/runtime behavior has been tested, and does not close the separate ongoing performance or eight-hour acceptance work.

## Reviewed scope and reasoning

- **PracticeView:** horizontal-first footer measures full-size nonwrapping action labels before using the stacked fallback; both actions retain semantic text, accessibility IDs, 44-point minimum regions and direct actions. Accessibility-size controls have opaque backing without introducing a hit-testing overlay. The motion menu explains system/global restrictions without changing the user's per-visit preference. Text-hide actions retain stable anchor/support and trigger only an optional decorative response. The changes do not add another presentation owner, visit counter, completion state, delay, or exit confirmation. Existing idempotent close/presentation/session logic was inspected for interaction, not reimplemented.
- **PresenceField and Metal:** new presence/edge weights stay within bounded ranges; fixed arrays match their loop bounds. All changed Canvas state is local value state, so opacity/clip modifications do not leak into sibling shells. Shader denominators have nonzero floors, output color/alpha are clamped, and alpha remains premultiplied. The material changes reuse the existing monotonic, phase-preserving MotionTimeline/response gates and introduce no independent timer, asynchronous allocation, retained GPU-resource collection, external texture, or unbounded loop. Decorative content stays accessibility-hidden and noninteractive.
- **Widget/Live Activity views:** default system background and semantic foreground replace the old custom lock-card palette without changing activity attributes, timeline, routes, stale logic or expiry policy. The shared footer retains absolute end time, offers a stacked fallback and preserves stale copy. Compact/minimal/expanded surfaces remain static. No notification/push permission or update mechanism was added. Actual material contrast and host size remain runtime matters; the source does not promise a specific backing color.
- **Icon resources/generator:** asset catalog references both existing files. Each PNG is 1024×1024, 8-bit; the default file is RGB and the dark appearance file is RGBA. Generator path data consists of complete cubic groups, bounded output size and balanced per-face graphics state. The authored generator is an offline development tool and is not included as app runtime code.
- **Packaging:** App and extension Info.plists use the same marketing/build substitutions; project settings specify 1.0.0 / build 2. Actual PBX source membership includes PresenceLight.metal only in the app, preserves separate extension resources, and places LongSoakTests and PracticePerformanceTests solely in their respective manual targets. The ordinary NowMindful and NowMindfulSystemSurfaces schemes do not include these manual test targets. No accidental runtime dependency on a test target was found. The run helper's explicit soak-device refusal and source-manifest expansion do not alter app behavior.

The current V2 contract in `docs/specs/v2-contracts.md` governs this review. Its untimed practice semantics supersede the earlier prototype's clock/completion requirements. Core scheduling, persistence, companion service and session policy have no diff in this review scope; prior findings are not reopened without new evidence.

## Evidence considered, without repeating runtime claims

Read `small-layout-v2.md`, `craft-qa-v2.md`, `material-motion-v2.md`, and `system-design-v2.md` in this directory and compared the relevant final source identities. The reports distinguish corrected harness failures from passes, app-selected dark appearance from actual system appearance, older material captures from the final footer, and simulator system surfaces from physical-device behavior. This review preserves those qualifications.

In particular, material/craft captures list the earlier PracticeView hash `0439273b…`; the final small-layout report identifies and verifies the later bounded footer/menu/opacity changes at `e0385b17…`. This review does not recast those separate runs as one freshly executed final-binary matrix. Native performance probes were still owned by the integration task during this review.

No new availability-sensitive framework call was introduced by the scoped changes: they reuse the established iOS17 SwiftUI/WidgetKit/ActivityKit surface. This is source assessment, not a fresh iOS17 runtime pass. Physical Always On, spoken VoiceOver traversal, device thermals/energy, and older OS host rendering remain distinct from static review and previously reported iOS27.2 simulator runs.

## Exact reviewed identities

| File | SHA-256 |
| --- | --- |
| App/UI/PracticeView.swift | `e0385b1744bbcdb93695f4aded8f5476c552840bae33db168951e98a68c7c142` |
| App/UI/PresenceField.swift | `658604c2f1d9df35ee009627cd9f17666cea375612fe34307f5b230a06d366b2` |
| App/Shaders/PresenceLight.metal | `66c88f30abd60316df97fc132f8a011342e10d405381378efa78066de0c6b04f` |
| Widgets/NowMindfulWidgets.swift | `f764d2ec22fc8e426cb7d65edb378940c79083cd3da04863de1183a28a8f9f3a` |
| App/Assets.xcassets/AppIcon.appiconset/Contents.json | `a399cea1cba1de1fea65b943fbdf0fa9a2e070af9bb39bdf6369f06097c8edb7` |
| App/Assets.xcassets/AppIcon.appiconset/AppIcon.png | `b63a2e797eae990a1e9ad7ca91dbf5eb4d470e1d41ddef756e98cdffd1c68cd0` |
| App/Assets.xcassets/AppIcon.appiconset/AppIconDark.png | `75a248f54f00dffeca76a5d8967796b4548e3baaa33c543ab61691d75d688ea8` |
| project.yml | `3ef0f47858fd4159f36f442e242adf22623be7177b93f8ab78daa80116aee9fc` |
| NowMindful.xcodeproj/project.pbxproj | `686e8f66ec816cb2e4e39a2d8939b276f068fd1852b09aa3d9d6ca98aa3b5c85` |

All existing observer/soak artifacts were preserved. The dedicated soak simulator and every other simulator were untouched by this review.

## Scoped follow-up: build 3 accessibility fixes

Read-only review of the tiny working-tree production delta after `a5cf45b829f213d44ec40d6b0352408ae6c69237`. **Code-only disposition: approved; no actionable correctness finding in this delta.** Focused native case M was being executed separately by the UI owner; this review neither ran nor claims its result.

- `NowView` adds the intrinsic reading scrim only at standard `.xxLarge` and `.xxxLarge`. It is attached to the invitation's background, so it follows that content's measured height rather than assuming a fixed text area. Negative horizontal padding spans the existing content gutters without changing layout. The 32-point fade is decorative, accessibility-hidden and noninteractive; these modifiers apply to the background, not to the invitation text or entry button. Other standard sizes and accessibility-size reading retain their previous branches. Actual composited contrast remains a native-rendering verification, not a ratio certified by this source review.
- `PracticeView` now instantiates PresenceField at accessibility sizes when the user hides text. Restoring text returns to the existing quiet reading background. The shared artwork component still receives `artworkMoves`; global motion, per-visit freeze, sheet/exit, system Reduce Motion and scene/visibility controls remain in force. No session/persistence/navigation changes or new timers/resources were introduced. The explicit Show Text and exit controls remain outside the decorative background. This removes the source condition responsible for the blank hidden-text screen without enabling graphics behind accessibility-size reading text.
- `project.yml` and both project build configurations now specify `CURRENT_PROJECT_VERSION = 3`, with `MARKETING_VERSION = 1.0.0`. Existing app/extension Info.plist substitutions share those values. This appropriately distinguishes the patch from measured build 2; build-2 performance/soak results are not relabeled as build-3 results.

Confirmed no diff to PresenceField, PresenceLight.metal, App/Services or Shared/Core relative to the stated base. No simulator/device operation or build was performed. The prepared standalone package smoke runner remains applicable and was not edited.

| Follow-up input | SHA-256 |
| --- | --- |
| App/UI/RootView.swift | `5f8eed08c708d9f5709e11d7ae102128f3d9720d7bfef8ef02089d369b105252` |
| App/UI/PracticeView.swift | `0f2ba1ac3a861d8fa1285bc66ec5c2311fdc7cd83d2cc6f1c3cd1b4f87bb3762` |
| project.yml | `b5a865aed55cb65d89698792da34feb902c4adfde104261af1b461bdadfcfe68` |
| NowMindful.xcodeproj/project.pbxproj | `cf4bdbaa6a8e08f4dd5c334a3294fe8ca95919e670d31358f98fc60c85c751b3` |
