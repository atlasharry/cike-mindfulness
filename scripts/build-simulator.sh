#!/bin/bash
set -euo pipefail
project_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$project_root"
mkdir -p artifacts/logs
log_directory="$(mktemp -d "$project_root/artifacts/logs/simulator-build.XXXXXX")"
build_log="$log_directory/build.log"
if xcodebuild -project NowMindful.xcodeproj -scheme NowMindful \
  -configuration Debug -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build/DerivedData \
  CODE_SIGNING_ALLOWED=NO build > "$build_log" 2>&1; then
  printf 'Simulator build ready: %s/build/DerivedData/Build/Products/Debug-iphonesimulator/NowMindful.app\n' "$project_root"
  printf 'Build log: %s\n' "$build_log"
else
  build_status=$?
  printf 'Simulator build failed. Full log: %s\n' "$build_log" >&2
  tail -n 80 "$build_log" >&2
  exit "$build_status"
fi
