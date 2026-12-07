#!/bin/bash
set -euo pipefail

project_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$project_root"

usage() {
  cat <<'EOF'
Usage: scripts/test-simulator.sh [SIMULATOR_UDID] [xcodebuild test options...]

Runs native XCUITests on one installed iPhone simulator compatible with the
project.yml iOS deployment target. If no UDID is given,
prefers the designated QA simulator, then an already booted iPhone, then an
available iPhone 16 Pro. The dedicated long-soak simulator is always excluded. Does not download runtimes,
create devices, or use signing.
Select a device with SIMULATOR_UDID; forwarded -destination options are not supported.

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

for argument in "$@"; do
  case "$argument" in
    -destination|-destination=*)
      printf 'Select a device with the first SIMULATOR_UDID argument; -destination is managed by this script.\n' >&2
      exit 2
      ;;
  esac
done

simulator_udid="$(xcrun simctl list --json | python3 -c '
import json, re, sys
from pathlib import Path

def version(value):
    return tuple(int(part) for part in (value.split(".") + ["0", "0"])[:3])

minimum = re.search(r"^\s*IPHONEOS_DEPLOYMENT_TARGET:\s*[\x22\x27]?([0-9.]+)",
                    Path("project.yml").read_text(), re.MULTILINE)
if minimum is None:
    sys.exit("Cannot read the iOS deployment target from project.yml.")
minimum_version = version(minimum.group(1))
data = json.load(sys.stdin)
runtimes = {runtime["identifier"] for runtime in data["runtimes"]
            if runtime.get("isAvailable") and runtime["identifier"].startswith("com.apple.CoreSimulator.SimRuntime.iOS-")
            and version(runtime["version"]) >= minimum_version}
iphone_type = "com.apple.CoreSimulator.SimDeviceType.iPhone-"
protected = "81825882-00A2-4735-AD69-4844784DF11D"
phones = [device for runtime, devices in data["devices"].items() if runtime in runtimes
          for device in devices if device.get("isAvailable")
          and device.get("deviceTypeIdentifier", "").startswith(iphone_type)
          and device["udid"] != protected]
target = sys.argv[1]
if target.upper() == protected:
    sys.exit("Refusing to alter the dedicated eight-hour soak simulator.")
if target:
    phones = [device for device in phones if device["udid"].lower() == target.lower()]
phones.sort(key=lambda device: (
    device["udid"] != "17BB6E55-DB12-4182-BD8C-BD1E43A3AE08",
    device["state"] != "Booted",
    device["deviceTypeIdentifier"] != iphone_type + "16-Pro",
    device["name"], device["udid"],
))
if not phones:
    sys.exit("Select an available iPhone running iOS " + minimum.group(1) + " or newer.")
print(phones[0]["udid"])
' "$simulator_udid")" || exit 2

# Start a new boot or wait for one already in progress.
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
