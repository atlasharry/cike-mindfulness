# Motion build 5 package verification

All three smoke cases passed on the QA17 iPhone 16 Pro simulator, with zero failures and zero skips. The installed app and embedded widget both reported **1.0.0 (5)**. Every one of the 14 installed files matched the exported Release product by relative path and SHA-256 before and after testing. The installation path, inode, creation time and modification time also matched across both snapshots. [Before](../../artifacts/motion-v5/package-check/smoke/installed-before.json) · [After](../../artifacts/motion-v5/package-check/smoke/installed-after.json)

The installed product came from the Release build of exported source revision `4938984b13c9cbaf478c6fdd9badb25681d9fa83`. The existing independent XCTest runner used `test-without-building` and launched the installed `com.local.cikemindfulness` app on `17BB6E55-DB12-4182-BD8C-BD1E43A3AE08`. [Build log](../../artifacts/motion-v5/package-check/release-build.log) · [Test summary](../../artifacts/motion-v5/package-check/smoke/test-summary.json)

| Case | Duration | Observation |
| --- | ---: | --- |
| First launch | 10.214 s | The onboarding action opened Home with its anchor and support text. |
| Breath | 70.624 s | The cue held for 22.482 s while the artwork changed. Manual freeze produced zero changed channels. Resuming changed 3,728,662 channels. Direct exit restored the same Home cue. |
| Emotion | 48.029 s | The cue held for 22.468 s while both successive artwork comparisons showed change. Direct exit restored the same Home cue. |

The pixel comparisons used a fixed region below the practice text and above the footer. The runner terminated the app after each visit. QA17 was released with build 5 installed. [Recorded checks](../../artifacts/motion-v5/package-check/smoke/probe-events.json) · [Native result](../../artifacts/motion-v5/package-check/smoke/PackageReleaseSmoke.xcresult)
