#!/bin/bash
set -euo pipefail
project_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$project_root"
mkdir -p artifacts/logs
xcodebuild -project NowMindful.xcodeproj -scheme NowMindful \
  -configuration Debug -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build/DerivedData \
  CODE_SIGNING_ALLOWED=NO build > artifacts/logs/simulator-build.log 2>&1
printf 'Simulator build ready: %s/build/DerivedData/Build/Products/Debug-iphonesimulator/NowMindful.app\n' "$project_root"
