#!/bin/bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: scripts/run-simulator.sh [SIMULATOR_UDID]
       scripts/run-simulator.sh --help

Builds and launches 此刻正念 on an iPhone simulator, then opens its simulator app.
Without a UDID, selects or creates the named iPhone 16 Pro on the newest
compatible installed iOS runtime. Supply a UDID to use an existing device.
The device must meet the project.yml iOS deployment target.
EOF
}

if [[ $# -gt 1 ]]; then
  printf 'Expected at most one simulator UDID.\n' >&2
  usage >&2
  exit 2
fi
case "${1:-}" in
  -h|--help) usage; exit 0 ;;
  -*) printf 'Unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
esac

project_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$project_root"
developer_directory="$(xcode-select --print-path)"
simulator_app="$developer_directory/../Applications/Simulator.app"
if [[ ! -d "$simulator_app" ]]; then
  simulator_app="$developer_directory/../Applications/DeviceHub.app"
fi
if [[ ! -d "$simulator_app" ]]; then
  printf 'No simulator app found in the selected Xcode installation: %s\n' "$developer_directory" >&2
  exit 2
fi
device_id="$(python3 - "${1:-}" <<'PY'
import json, re, subprocess, sys
from pathlib import Path

def version(value):
    return tuple(int(part) for part in (value.split(".") + ["0", "0"])[:3])

protected = "81825882-00A2-4735-AD69-4844784DF11D"
target = sys.argv[1].upper()
if target == protected:
    sys.exit("Refusing to alter the dedicated eight-hour soak simulator.")

minimum = re.search(r"^\s*IPHONEOS_DEPLOYMENT_TARGET:\s*[\x22\x27]?([0-9.]+)",
                    Path("project.yml").read_text(), re.MULTILINE)
if minimum is None:
    sys.exit("Cannot read the iOS deployment target from project.yml.")
minimum_version = version(minimum.group(1))
data = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "--json"]))
runtimes = {runtime["identifier"]: runtime for runtime in data["runtimes"]
            if runtime.get("isAvailable") and runtime["identifier"].startswith("com.apple.CoreSimulator.SimRuntime.iOS-")
            and version(runtime["version"]) >= minimum_version}
iphone_type = "com.apple.CoreSimulator.SimDeviceType.iPhone-"
if target:
    match = next((device for runtime, devices in data["devices"].items() if runtime in runtimes
                  for device in devices if device["udid"].upper() == target and device.get("isAvailable")
                  and device.get("deviceTypeIdentifier", "").startswith(iphone_type)), None)
    if match is None:
        sys.exit("Simulator must be an available iPhone running iOS " + minimum.group(1) + " or newer: " + target)
    device_id = match["udid"]
else:
    model = iphone_type + "16-Pro"
    compatible = [runtime for runtime in runtimes.values()
                  if any(device.get("identifier") == model for device in runtime.get("supportedDeviceTypes", []))]
    if not compatible:
        sys.exit("No installed runtime supports iPhone 16 Pro running iOS " + minimum.group(1)
                 + " or newer. Install a compatible iOS runtime in Xcode.")
    runtime = max(compatible, key=lambda runtime: version(runtime["version"]))["identifier"]
    name = "此刻正念 · iPhone 16 Pro"
    match = next((device for device in data["devices"].get(runtime, [])
                  if device.get("isAvailable") and device["name"] == name
                  and device.get("deviceTypeIdentifier") == model), None)
    if match:
        device_id = match["udid"]
    else:
        device_id = subprocess.check_output(["xcrun", "simctl", "create", name, model, runtime], text=True).strip()
if device_id.upper() == protected:
    sys.exit("Refusing to alter the dedicated eight-hour soak simulator.")
print(device_id.upper())
PY
)" || exit 2

# Start a new boot or wait for one already in progress.
xcrun simctl bootstatus "$device_id" -b
scripts/build-simulator.sh
xcrun simctl install "$device_id" build/DerivedData/Build/Products/Debug-iphonesimulator/NowMindful.app
xcrun simctl launch "$device_id" com.local.cikemindfulness
open "$simulator_app"
printf 'Running on simulator: %s\n' "$device_id"
