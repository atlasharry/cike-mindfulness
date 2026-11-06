#!/bin/bash
set -euo pipefail
project_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$project_root"
if command -v xcodegen >/dev/null 2>&1; then
  xcodegen generate
elif [ -x .tools/xcodegen/xcodegen/bin/xcodegen ]; then
  .tools/xcodegen/xcodegen/bin/xcodegen generate
else
  printf 'Install XcodeGen 2.46.0 or newer to regenerate. The committed .xcodeproj can be opened directly.\n' >&2
  exit 1
fi
