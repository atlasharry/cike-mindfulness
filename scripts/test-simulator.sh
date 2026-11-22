#!/bin/bash
set -euo pipefail

project_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$project_root"

usage() {
  cat <<'EOF'
Usage: scripts/test-simulator.sh [SIMULATOR_UDID] [xcodebuild test options...]

Runs native XCUITests on one installed iPhone simulator. If no UDID is given,
prefers the designated QA simulator, then an already booted iPhone, then an
available iPhone 16 Pro. The dedicated long-soak simulator is always excluded. Does not download runtimes,
create devices, or use signing.

Examples:
  scripts/test-simulator.sh
  scripts/test-simulator.sh UUID -only-testing:NowMindfulUITests/NowMindfulUITests/testHColdPracticeURLAndTrueWarmRoutesCoordinateOpenSheets

Artifacts: artifacts/untimed-v2-ui/<timestamp>/TestResults.xcresult, test.log,
and before/after SHA-256 source manifests.
Screenshot attachments are preserved inside the xcresult bundle. To export:
  xcrun xcresulttool export attachments --path PATH/TestResults.xcresult --output-path PATH/attachments
EOF
}

if [[ "${1:-}" == "--help" || "${1:-}" == "-h" ]]; then usage; exit 0; fi

simulator_udid=""
if [[ $# -gt 0 && "$1" != -* ]]; then simulator_udid="$1"; shift; fi

if [[ -z "$simulator_udid" ]]; then
  simulator_udid="$(xcrun simctl list devices available --json | python3 -c '
import json, sys
data = json.load(sys.stdin)
iphone_type = "com.apple.CoreSimulator.SimDeviceType.iPhone-"
phones = [device for devices in data["devices"].values() for device in devices
          if device.get("isAvailable") and device.get("deviceTypeIdentifier", "").startswith(iphone_type)
          and device["udid"] != "81825882-00A2-4735-AD69-4844784DF11D"]
phones.sort(key=lambda device: (
    device["udid"] != "17BB6E55-DB12-4182-BD8C-BD1E43A3AE08",
    device["state"] != "Booted",
    device["deviceTypeIdentifier"] != iphone_type + "16-Pro",
    device["name"], device["udid"],
))
if phones: print(phones[0]["udid"])
')"
fi

if [[ -z "$simulator_udid" ]]; then
  printf 'No available iPhone simulator. Install an iOS runtime and create a device in Xcode, then rerun.\n' >&2
  exit 2
fi

if [[ "$simulator_udid" == "81825882-00A2-4735-AD69-4844784DF11D" ]]; then
  printf 'Refusing to alter the dedicated eight-hour soak simulator.\n' >&2
  exit 2
fi

device_state="$(xcrun simctl list devices available --json | python3 -c '
import json, sys
target = sys.argv[1]
for devices in json.load(sys.stdin)["devices"].values():
    for device in devices:
        if (device["udid"] == target and device.get("isAvailable")
                and device.get("deviceTypeIdentifier", "").startswith("com.apple.CoreSimulator.SimDeviceType.iPhone-")):
            print(device["state"])
            sys.exit(0)
sys.exit(1)
' "$simulator_udid")" || { printf 'Simulator must be an available iPhone: %s\n' "$simulator_udid" >&2; exit 2; }

if [[ "$device_state" != "Booted" ]]; then xcrun simctl boot "$simulator_udid"; fi
xcrun simctl bootstatus "$simulator_udid" -b

run_directory="$project_root/artifacts/untimed-v2-ui/$(date +%Y%m%d-%H%M%S)-$$"
mkdir -p "$run_directory"
printf 'Running native UI tests on %s\nArtifacts: %s\n' "$simulator_udid" "$run_directory"

source_manifest() {
  python3 - "$1" <<'PYMANIFEST'
import datetime, hashlib, json, pathlib, subprocess, sys
root = pathlib.Path.cwd()
paths = sorted(p for base in ("App", "Shared", "Widgets", "Tests", "scripts", "Config",
                             "NowMindful.xcodeproj/xcshareddata")
               for p in (root / base).rglob("*")
               if p.is_file() and ".DS_Store" not in p.name
               and "__pycache__" not in p.relative_to(root).parts
               and p.suffix not in (".pyc", ".pyo"))
paths += [root / "Package.swift", root / "project.yml", root / "NowMindful.xcodeproj/project.pbxproj"]
data = {"utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
        "git_head": subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip(),
        "sha256": {str(p.relative_to(root)): hashlib.sha256(p.read_bytes()).hexdigest() for p in paths}}
pathlib.Path(sys.argv[1]).write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n")
PYMANIFEST
}
source_manifest "$run_directory/source-before.json"
trap 'source_manifest "$run_directory/source-after.json"' EXIT

xcodebuild -project NowMindful.xcodeproj -scheme NowMindful \
  -configuration Debug -sdk iphonesimulator \
  -destination "platform=iOS Simulator,id=$simulator_udid" \
  -derivedDataPath build/UITestDerivedData \
  -resultBundlePath "$run_directory/TestResults.xcresult" \
  -parallel-testing-enabled NO \
  CODE_SIGNING_ALLOWED=NO test "$@" 2>&1 | tee "$run_directory/test.log"

printf 'Native UI test results: %s/TestResults.xcresult\n' "$run_directory"
