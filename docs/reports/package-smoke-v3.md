# Source-package Release smoke — build 3

**Passed: 3 tests, zero failures or skips.** Executed on the assigned preview iPhone16Pro simulator `0165D584-9827-4E54-BF93-2B3C434C3EA8` at 2026-11-07 04:50–04:53 Asia/Shanghai. The installed source-package Release app remained unchanged throughout the tests. Two genuine, untrimmed simulator movies are each longer than twenty seconds.

## Artifact identity and isolation

Root independently exported and extracted source revision `10f9a890dc6d20516fb55d545da4de5d49ad83c4`, verified its 43 runtime inputs, ran its core/content/state checks and built Release before assigning this smoke task. Those earlier build/check results are not counted as work repeated here. The tested app/extension metadata is **1.0.0 (3), Release, iOS17 minimum / simulator27.2 SDK**.

Installed-before evidence: `artifacts/package-rebuild/installed-before-smoke.json`.
Installed-after evidence: `artifacts/package-rebuild/installed-after-smoke.json`.
Built artifact: `build/PackagedReleaseDerivedData/Build/Products/Release-iphonesimulator/NowMindful.app`.

Tests used only the prepared isolated `PackageSmokeProbe` Release runner and its opt-in `.xctestrun`, via `xcodebuild test-without-building`. Reinspection confirmed `UseUITargetAppProvidedByTests=true`, no `UITargetAppPath`/`UITargetAppBundleIdentifier`, and dependencies consisting solely of the runner and its test bundle. The main app project/scheme was not built or invoked. Prepared probe source/configuration hashes still match `probe-source-config-sha256.json`; no harness edit or assertion weakening was needed.

The test reset only the dedicated `--ui-testing` suite and removed the one-shot reset argument after each launch. No ordinary-user-data reset, companion screen/action, ActivityKit request, permission, clock change, OS setting change or private API was used.

## Actual test outcomes

All evidence below is under `artifacts/package-rebuild/SmokeProbe/v3-run/`.

| Native case | Result | Evidence |
| --- | --- | --- |
| First launch onboarding → Home | Passed, 12.294 s | `Onboarding.xcresult`, `onboarding.log`, 2 native screenshots. Actual onboarding action opens Home with nonempty anchor/support. |
| Ordinary Home → breath; stable cue/moving artwork; freeze/resume; direct exit | Passed, 71.959 s | `Breath.xcresult`, `breath.log`, 8 native screenshots. Same Home cue appears in the practice and is restored after direct exit. |
| Ordinary Home → emotion; stable cue/moving artwork; direct exit | Passed, 49.012 s | `Emotion.xcresult`, `emotion.log`, 4 native screenshots. Same cue transfer, stability and direct-return assertions. |

Each family test selected the real Home family control and tapped the ordinary entry button. The full exact anchor/support remained unchanged; retired timed-control IDs were absent. Public app-state samples remained foreground throughout measured waits. No history/completion score or practice timer was inferred.

### Pixel checks

Both visits used a fixed screenshot-pixel region `(x:60, y:1022, width:1086, height:1246)`, derived from actual support/footer geometry and excluding status text, instructions and controls.

| Check | Changed RGBA channels |
| --- | ---: |
| Breath first → middle | 2,726,022 |
| Breath middle → end | 2,797,418 |
| Breath frozen pair | **0** |
| Breath resumed pair | 2,238,191 |
| Emotion first → middle | 3,293,160 |
| Emotion middle → end | 3,305,971 |

Measured stable windows, including screenshot/assertion overhead, were 22.6664 s for breath and 22.5769 s for emotion. These are actual image-change observations and a bounded exact-freeze check, not FPS, device-energy, thermal or GPU-performance measurements.

## Genuine Release recordings and visual inspection

The existing public `scripts/capture-simulator-motion.py` watched each family log for `recording-window-ready`, waited for `simctl`'s recording-start confirmation, recorded 20.5 seconds, then finalized via SIGINT. Test READY/START/END JSON markers and recorder output are preserved in the corresponding logs. Recording begins during the three-second quiet lead; the entire recording remains inside the already-open, stationary practice scene, before the freeze menu or exit.

| Raw movie | Native size | Actual asset duration | Bytes |
| --- | --- | ---: | ---: |
| [Breath Release build 3](../../artifacts/package-rebuild/SmokeProbe/v3-run/breath-release-build3.mov) | 1206×2622 | 20.5100 s | 47,306,738 |
| [Emotion Release build 3](../../artifacts/package-rebuild/SmokeProbe/v3-run/emotion-release-build3.mov) | 1206×2622 | 20.5083 s | 37,202,050 |

Original movies were not trimmed, recolored, cropped or retimed. `movie-metadata.json` records AVFoundation asset durations; `summary-and-media-provenance.json` records their hashes, bytes, test events and PNG hashes.

`breath-frames/` and `emotion-frames/` retain native-size PNG extractions near 1, 10 and 19 seconds with requested/actual PTS in `frames.json`. All six were inspected: both scenes retain readable anchor/support, visible direct exit, the shipped footer and ordinary navigation; no menu, recorder UI or navigation transition intrudes into these sampled frames. Breath geometry and emotion light boundaries change while text remains stable. The native first-Home screenshot was also inspected. These are sampled-frame observations combined with real pixel checks, not an assertion that every encoded frame was manually reviewed.

## Installed Release preservation

Post-run verification independently read the installed app path and hashed every file. All **14 installed bundle files** match the pre-smoke snapshot exactly, including main executable, embedded extension, Metal library, Assets.car, privacy manifest, Info.plists and offline JSON.

- Bundle path stayed `.../Containers/Bundle/Application/A5395D10-315F-467F-8562-4E8E0779D59C/NowMindful.app`.
- Bundle inode `23230052`, creation time `1793997947.1665192`, modification time `1793997947.1816316`: unchanged.
- Main executable SHA-256: `8411896fd7e11791890e67876e928f85af7fd546850818a135acb843680a2328`.
- Metal library SHA-256: `d2f50277ebe40ef6c23360dc97ed590ba491b21864d6d1a340e0bf50e54556ec`.
- Data-container path/inode/creation/modification identity also unchanged. This is container identity, not a claim that UI-test preference contents were unchanged.
- Public post-teardown process listing contained no target-app process.

This establishes that the isolated smoke runner did not replace the installed package-built Release app with a Debug or other app artifact.

## Release state and limits

Preview0165 was released after the final evidence read, in portrait with the assigned Light / Large / Reduce Motion OFF settings unchanged and the target app terminated by teardown. No companion was created. No other simulator, QA17 long-stay, or soak8182 was operated. Runtime source, main project, prepared tests and existing historical plan were not edited; only this report and new run/provenance artifacts were written.

This validates bounded smoke behavior and current Release movies from the freshly extracted source package. It complements, rather than reclaims, the earlier broader 11-test suite, focused accessibility cases, separate performance work and eight-hour observation. It is not physical-device validation or a new dark/large-accessibility/system-widget acceptance pass.
