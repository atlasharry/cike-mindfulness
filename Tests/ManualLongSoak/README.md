# Manual eight-hour ActivityKit observation

This target deliberately starts an activity, terminates the app and leaves the
system to own its lifetime. It is excluded from both ordinary test schemes.
Never run it on a personal, QA or already-observed simulator.

`NowMindfulManualLongSoak` skips before launching the app unless both the opt-in
and the exact simulator UDID reach its test-runner environment. The Apple
`xcodebuild` `TEST_RUNNER_` prefix forwards these values with the prefix removed.
Use a newly created dedicated device and a new result path:

```sh
TEST_RUNNER_CIKE_ENABLE_EIGHT_HOUR_SOAK=1 \
TEST_RUNNER_CIKE_SOAK_DEVICE=NEW_DEDICATED_SIMULATOR_UDID \
xcodebuild -project NowMindful.xcodeproj \
  -scheme NowMindfulManualLongSoak \
  -destination 'platform=iOS Simulator,id=NEW_DEDICATED_SIMULATOR_UDID' \
  -derivedDataPath build/ManualSoakDerivedData \
  -resultBundlePath artifacts/manual-soak/NEW_RESULT.xcresult \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO \
  -only-testing:ManualLongSoakTests/LongSoakTests/testStartEightHourSoak test
```

The start result is not an eight-hour pass. Preserve the request-time window,
observe the system surface before and after the cap without relaunching or
reinstalling the app, then separately verify app reconciliation. A finished
activity may remain on the lock screen after leaving the Dynamic Island.

The ongoing 2026-11-06/07 observation has its own installation and evidence.
Do not run this updated target on that device to “refresh” the test.
