#!/bin/bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: scripts/run-simulator.sh [SIMULATOR_UDID]
       scripts/run-simulator.sh --help

Builds and launches 此刻正念 on an iPhone simulator, then opens its simulator app.
Without a UDID, selects or creates the named iPhone 16 Pro on the newest
compatible installed iOS runtime. Supply a UDID to use an existing device.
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
device_id="${1:-}"
if [ -z "$device_id" ]; then
  device_id="$(python3 - <<'PY'
import json,subprocess,sys
def read(*args):
    return json.loads(subprocess.check_output(['xcrun','simctl',*args,'-j']))
runtimes=[r for r in read('list','runtimes')['runtimes'] if r.get('isAvailable') and r['identifier'].startswith('com.apple.CoreSimulator.SimRuntime.iOS-') and any(d.get('identifier')=='com.apple.CoreSimulator.SimDeviceType.iPhone-16-Pro' for d in r.get('supportedDeviceTypes',[]))]
if not runtimes:
    sys.exit('No runtime compatible with iPhone 16 Pro. Run: xcodebuild -downloadPlatform iOS -buildVersion 24B8117 -architectureVariant arm64')
runtime=max(runtimes,key=lambda r:tuple(int(n) for n in r['version'].split('.')))['identifier']
name='此刻正念 · iPhone 16 Pro'
devices=read('list','devices')['devices'].get(runtime,[])
match=next((d for d in devices if d.get('isAvailable') and d['name']==name
            and d.get('deviceTypeIdentifier')=='com.apple.CoreSimulator.SimDeviceType.iPhone-16-Pro'),None)
if match: print(match['udid'])
else: print(subprocess.check_output(['xcrun','simctl','create',name,'com.apple.CoreSimulator.SimDeviceType.iPhone-16-Pro',runtime],text=True).strip())
PY
)"
fi
device_id="$(printf '%s' "$device_id" | tr '[:lower:]' '[:upper:]')"
if [[ "$device_id" == "81825882-00A2-4735-AD69-4844784DF11D" ]]; then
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
' "$device_id")" || { printf 'Simulator must be an available iPhone: %s\n' "$device_id" >&2; exit 2; }

if [[ "$device_state" != "Booted" ]]; then xcrun simctl boot "$device_id"; fi
xcrun simctl bootstatus "$device_id" -b
scripts/build-simulator.sh
xcrun simctl install "$device_id" build/DerivedData/Build/Products/Debug-iphonesimulator/NowMindful.app
xcrun simctl launch "$device_id" com.local.cikemindfulness
open "$simulator_app"
printf 'Running on simulator: %s\n' "$device_id"
