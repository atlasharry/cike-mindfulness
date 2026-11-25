#!/bin/bash
set -euo pipefail

project_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$project_root"
check_directory="$(mktemp -d "${TMPDIR:-/tmp}/cike-core-checks.XXXXXX")"
trap 'rm -rf "$check_directory"' EXIT

xcrun swift test
python3 scripts/validate_content.py
python3 -m unittest discover -s Tests/ContentTests -v
python3 -m unittest discover -s Tests/PerformanceTests -v

# Compile production state types. The session harness substitutes only
# AppModel's recording boundary; it does not copy session behavior.
xcrun swiftc -swift-version 6 Shared/Core/*.swift \
  App/State/PracticeSession.swift Tests/StateTests/UntimedSessionChecks.swift \
  -o "$check_directory/untimed-session"
"$check_directory/untimed-session"
xcrun swiftc -swift-version 6 App/Services/MotionDriver.swift \
  Tests/StateTests/MotionDriverChecks.swift -o "$check_directory/motion-driver"
"$check_directory/motion-driver"
