# Historical V1 motion probe

`MotionRuntimeTests.swift` is preserved for the evidence in
[`motion-runtime-v2.md`](../../reports/motion-runtime-v2.md). Despite that early
report's filename, the probe still exercised a timed practice and explicit
foreground resume. Those are no longer product requirements.

This directory is outside every Xcode source rule. Current untimed rendering,
freeze, system Reduce Motion and automatic foreground resume are covered by
`Tests/SystemSurfaceTests/UntimedMotionTests.swift` and its dated native results.
