#!/bin/bash
set -euo pipefail

project_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$project_root"

usage() {
  cat <<'EOF'
Usage: scripts/test-simulator.sh [SIMULATOR_UDID] [xcodebuild test options...]

Runs native XCUITests on one installed iPhone simulator. If no UDID is given,
prefers an already booted iPhone, then an available iPhone 16 Pro, then another
available iPhone. Does not download runtimes, create devices, or use signing.

Examples:
  scripts/test-simulator.sh
  scripts/test-simulator.sh UUID -only-testing:NowMindfulUITests/NowMindfulUITests/testColdLaunchPracticeURLReachesRequestedPractice

Artifacts: artifacts/uitests/<timestamp>/TestResults.xcresult and test.log.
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
phones = [device for devices in data["devices"].values() for device in devices
          if device.get("isAvailable") and "iPhone" in device["name"]]
phones.sort(key=lambda device: (device["state"] != "Booted", device["name"] != "iPhone 16 Pro", device["name"]))
if phones: print(phones[0]["udid"])
')"
fi

if [[ -z "$simulator_udid" ]]; then
  printf 'No available iPhone simulator. Install an iOS runtime and create a device in Xcode, then rerun.\n' >&2
  exit 2
fi

device_state="$(xcrun simctl list devices available --json | python3 -c '
import json, sys
target = sys.argv[1]
for devices in json.load(sys.stdin)["devices"].values():
    for device in devices:
        if device["udid"] == target and device.get("isAvailable"):
            print(device["state"])
            sys.exit(0)
sys.exit(1)
' "$simulator_udid")" || { printf 'Simulator is missing or unavailable: %s\n' "$simulator_udid" >&2; exit 2; }

if [[ "$device_state" != "Booted" ]]; then xcrun simctl boot "$simulator_udid"; fi
xcrun simctl bootstatus "$simulator_udid" -b

run_directory="$project_root/artifacts/uitests/$(date +%Y%m%d-%H%M%S)-$$"
mkdir -p "$run_directory"
printf 'Running native UI tests on %s\nArtifacts: %s\n' "$simulator_udid" "$run_directory"

xcodebuild -project NowMindful.xcodeproj -scheme NowMindful \
  -configuration Debug -sdk iphonesimulator \
  -destination "platform=iOS Simulator,id=$simulator_udid" \
  -derivedDataPath build/UITestDerivedData \
  -resultBundlePath "$run_directory/TestResults.xcresult" \
  -parallel-testing-enabled NO \
  CODE_SIGNING_ALLOWED=NO test "$@" 2>&1 | tee "$run_directory/test.log"

printf 'Native UI test results: %s/TestResults.xcresult\n' "$run_directory"
