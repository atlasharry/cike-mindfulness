# Post-expiry foreground reconciliation — actual result

**Passed: 1 native XCTest, zero failures/skips, 19.372 seconds.** Ran only on dedicated soak simulator `81825882-00A2-4735-AD69-4844784DF11D`, after root explicitly authorized post-expiry app launch and confirmed independent system evidence was saved. The test finished **2026-11-07 07:12:54 Asia/Shanghai**.

## Sequence and observed behavior

Root's preceding independent evidence is separate: `artifacts/soak-v2/after-cap/Observation.xcresult` and `cap-island.mov` captured the system expiry before any target-app relaunch. This report does not replace that observation with a foreground cleanup result.

The recovery probe passed its explicit opt-in, native simulator-ID and not-before guards. Supplied epoch `1794006420` is **07:07:00 CST**, strictly after the 07:06:40 floor. It launched the existing original app at approximately **07:12:38**, using `--ui-testing --skip-onboarding` without reset or deep link.

Through the old UI's actual Home companion entry, the test scrolled before requiring the controls and verified:

- `companion.start` exists, is visible and enabled.
- `companion.end` is absent.
- `companion.error` is absent.
- The inactive state remains after the additional two-second check.

Neither Start nor End was tapped. The test closed the sheet, pressed Home, captured SpringBoard, then revealed Notification Center using a public top-left downward drag. All three native screenshots were visually inspected:

1. The original app displays its inactive companion page with “开启 8 小时陪伴”.
2. Home has no visible companion island.
3. Notification Center has no active or stale companion card in the captured host.

The post-reconciliation system tree also exposed neither the companion label, absolute end footer nor stale copy. The visual inspection and app assertions support **no automatic renewal in this observed foreground-reconciliation interval**; absence of an accessibility string alone is not used as proof. The earlier system-owned stale card and this later post-launch empty host are intentionally distinct observations.

## Original installation preserved

Before/after records are `artifacts/soak-recovery-probe/installed-before-recovery.json` and `installed-after-recovery.json`. Both were read immediately around this run. The originally installed app reports **version 1.0, build 1**; this is the original soak installation, not the later package Release build 3.

- Same bundle path: `.../Containers/Bundle/Application/83E74A03-12E1-404F-8E8B-0E07E898BF28/NowMindful.app`.
- Same inode `22990812`, creation time `1793977516.712679`, modification time `1793977516.712679`.
- All **17 bundle-file SHA-256 values** unchanged, including the original executable, embedded extension and resources.
- Same data-container path `.../Containers/Data/Application/91241F3B-139A-445B-A46A-38510E149008`, inode `22990849`, creation/modification times. Container identity is preserved; this does not claim launching the app makes no ordinary preference writes.
- No matching target-app process before launch or after teardown.

The isolated Release **runner** used `UseUITargetAppProvidedByTests=true` with no AUT path/identifier/dependency/product. Only an opt-in run-file copy was created beside its preserved original. No target app installation, update, build, reset, ActivityKit start/end action, permission/time/appearance change or private API was used. Original probe source/project/config hashes remain unchanged.

## Evidence files

All recovery evidence is under `artifacts/soak-recovery-probe/`:

- `PostExpiryRecovery.xcresult` and `recovery-test.log` (`TEST EXECUTE SUCCEEDED`).
- `attachments/manifest.json`: maps all six original exported screenshot/tree attachments.
- Inactive app: `attachments/6683DE60-B817-4E4D-8C60-72865E1B66D6.png`; tree `2BECEFE5-F03E-402B-95F3-9D59486A234D.txt`.
- Home: `attachments/D68CDE9A-1AC8-45D9-8E3D-D8A8CFFA6D0C.png`; tree `6CEB7412-18C2-4033-8E4A-D2947D1C98A0.txt`.
- Notification Center: `attachments/2BD448FB-7D18-40FA-AA19-EABCE04ABC06.png`; tree `B670DCAC-F631-402A-B49E-FE49214F4876.txt`.
- `result-provenance.json`: timestamped `SOAK_RECOVERY_EVENT` entries, source/config unchanged check and exported attachment hashes.

## Release and limits

Teardown terminated only the app launched by this test and restored Home. Dedicated8182 was released with its original installation retained. No other simulator or main-runtime/project/test source was changed. The preparation plan remains historical.

This is simulator evidence for post-expiry foreground reconciliation and the observed lack of renewal. System-driven expiry before launch is established by root's separate observation, and physical-device behavior remains deferred.
