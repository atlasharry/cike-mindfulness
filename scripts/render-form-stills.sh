#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
work="$(mktemp -d "${TMPDIR:-/tmp}/cike-stills.XXXXXX")"
trap 'rm -rf "$work"' EXIT
xcrun -sdk macosx metal -std=metal3.0 -c App/Shaders/Relief.metal -o "$work/studio.air"
xcrun -sdk macosx metallib "$work/studio.air" -o "$work/studio.metallib"
xcrun swiftc -swift-version 5 -parse-as-library Shared/Core/Models.swift Shared/Core/PresenceRhythm.swift \
    App/Rendering/ReliefRenderer.swift scripts/render-form-stills.swift -o "$work/render"
"$work/render" "$work/studio.metallib" Shared/Visuals/Forms.xcassets
