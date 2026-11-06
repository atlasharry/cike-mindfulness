#!/bin/bash
set -euo pipefail
project_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$project_root"
device_id="${1:-}"
if [ -z "$device_id" ]; then
  device_id="$(python3 - <<'PY'
import json,subprocess,sys
def read(*args):
    return json.loads(subprocess.check_output(['xcrun','simctl',*args,'-j']))
runtimes=[r for r in read('list','runtimes')['runtimes'] if r.get('isAvailable') and r['identifier'].startswith('com.apple.CoreSimulator.SimRuntime.iOS-')]
if not runtimes:
    sys.exit('No iOS simulator runtime. Run: xcodebuild -downloadPlatform iOS -buildVersion 27.2')
runtime=max(runtimes,key=lambda r:tuple(int(n) for n in r['version'].split('.')))['identifier']
name='此刻正念 · iPhone 16 Pro'
devices=read('list','devices')['devices'].get(runtime,[])
match=next((d for d in devices if d.get('isAvailable') and d['name']==name),None)
if match: print(match['udid'])
else: print(subprocess.check_output(['xcrun','simctl','create',name,'com.apple.CoreSimulator.SimDeviceType.iPhone-16-Pro',runtime],text=True).strip())
PY
)"
fi
if ! xcrun simctl list devices booted -j | python3 -c 'import json,sys; uid=sys.argv[1]; ds=json.load(sys.stdin)["devices"]; sys.exit(0 if any(d["udid"]==uid for v in ds.values() for d in v) else 1)' "$device_id"; then
  xcrun simctl boot "$device_id"
fi
xcrun simctl bootstatus "$device_id" -b
scripts/build-simulator.sh
xcrun simctl install "$device_id" build/DerivedData/Build/Products/Debug-iphonesimulator/NowMindful.app
xcrun simctl launch "$device_id" com.local.cikemindfulness
open /Applications/Xcode.app/Contents/Applications/DeviceHub.app
printf 'Running on simulator: %s\n' "$device_id"
