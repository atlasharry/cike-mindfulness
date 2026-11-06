# Post-expiry existing-app reconciliation probe

**Prepared and isolated-runner compiled only; no simulator action or test execution.** Root must first capture the dedicated simulator's independent post-expiry island/card evidence, then explicitly assign it for this later reconciliation. Launching the app is deliberately separated from observing system expiry.

Project/source: `artifacts/soak-recovery-probe/SoakRecoveryProbe.xcodeproj` and `RecoveryTests/SoakRecoveryTests.swift`. Build output: `artifacts/soak-recovery-probe/build.log` ends in `TEST BUILD SUCCEEDED` (Release, generic iOS Simulator). `source-config-sha256.json` preserves source/project/generated-run identities; test source SHA-256 is `310494cc55827e487960af86692bef53d7afa52cbf059ae5b16063c7f02fe7c2`.

## Guards and app preservation

Before any target-app or SpringBoard action, setup requires all of:

- `MINDFUL_SOAK_RECOVERY_OPT_IN=1`.
- Finite `MINDFUL_SOAK_RECOVERY_NOT_BEFORE_EPOCH` strictly later than **2026-11-07 07:06:40 Asia/Shanghai** (`2026-11-06T23:06:40Z`).
- Current time at or after that supplied epoch; an early invocation skips immediately, without waiting or changing the clock.
- Native test-process `SIMULATOR_UDID` exactly `81825882-00A2-4735-AD69-4844784DF11D`.

The original generated `.xctestrun` contains no opt-in. Teardown returns immediately unless this test actually began launching the app. A skipped test does not terminate an existing app or press Home. XCTest necessarily installs/launches its **own runner** before setup, so root must not invoke even the guarded test on a simulator before the independent observation and assignment.

The project has only a UI test target, no AUT dependency, no `TEST_TARGET_NAME`, and isolated products. `generated-config-audit.json` confirms `UseUITargetAppProvidedByTests=true`, absent `UITargetAppPath`/`UITargetAppBundleIdentifier`, and only runner/test-bundle dependent paths. Keep NowMindful.app out of this products directory. The runner must use `test-without-building` against its own `.xctestrun`; never build/test the main app scheme on the soak device.

## One bounded test

Reviewed UI identifiers and launch handling directly at `9c789fa`: `home.companion`, `companion.start`, `companion.end`, `companion.error`, and `sheet.done` are present. The probe:

1. Launches the **existing installed app** with `--ui-testing --skip-onboarding` and Chinese locale/language arguments; no reset flag, deep link or new app product.
2. Scrolls before requiring the Home companion entry, taps that entry, then scrolls before requiring the Start row. Requires Start visible/enabled, End absent, and no error; checks inactive state again after two seconds. It never taps Start or End.
3. Captures app screenshot/tree, closes the sheet through its stable `sheet.done` identifier, presses Home and captures SpringBoard, then uses a public top-left downward drag to capture Notification Center.
4. Records exposed companion/footer/stale labels as observations, not proof from absence. A system-owned old ended card is distinguished from a newly active companion during visual inspection. Teardown terminates only the app this probe launched and restores Home.

This proves bounded foreground reconciliation only if its assertions pass. App launch naturally invokes the old app's existing refresh/cleanup logic; that is the behavior under test. Its evidence cannot establish what the system displayed **before** launch, which is why root's independent expiry captures must come first. No ActivityKit request, explicit start/end action, permission, clock, orientation or appearance change is performed by this test.

## Root execution after observation and assignment

First record the originally installed app path/inode/birthtime and all bundle-file hashes without replacing it. Preserve the independent system screenshots/trees and their timestamps. Then create an opt-in copy **beside** the original generated run file so `__TESTROOT__` remains valid:

```python
from pathlib import Path
from datetime import datetime
import plistlib
root = Path('artifacts/soak-recovery-probe/DerivedData/Build/Products')
source = root / 'SoakRecoveryProbe_iphonesimulator27.2-arm64-x86_64.xctestrun'
data = plistlib.loads(source.read_bytes())
target = data['SoakRecoveryTests']
env = target.setdefault('EnvironmentVariables', {})
env['MINDFUL_SOAK_RECOVERY_OPT_IN'] = '1'
# Choose an explicit post-expiry instant only after independent capture is saved.
env['MINDFUL_SOAK_RECOVERY_NOT_BEFORE_EPOCH'] = str(
    datetime.fromisoformat('2026-11-07T07:07:00+08:00').timestamp())
(root / 'SoakRecoveryProbe-opt-in.xctestrun').write_bytes(plistlib.dumps(data))
```

Do not inject/override `SIMULATOR_UDID`; it must come from the actual runner environment. Reinspect the copy for absence of AUT fields/products, then:

```sh
xcodebuild test-without-building \
  -xctestrun artifacts/soak-recovery-probe/DerivedData/Build/Products/SoakRecoveryProbe-opt-in.xctestrun \
  -destination 'platform=iOS Simulator,id=81825882-00A2-4735-AD69-4844784DF11D' \
  -parallel-testing-enabled NO \
  -resultBundlePath artifacts/soak-recovery-probe/PostExpiryRecovery.xcresult
```

Afterward compare the old app's path/inode/birthtime/all file hashes again, export attachments, and inspect the actual Home/Notification Center captures. Keep `SOAK_RECOVERY_EVENT` logs and app/system evidence separate from the prior independent expiry observation. Compilation is the only current verification; no recovery result is claimed in this preparation report.
