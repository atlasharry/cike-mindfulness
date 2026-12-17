import Foundation
import XCTest
@testable import NowMindfulCore

final class BreathingHapticsPreferencesTests: XCTestCase {
    @MainActor func testLegacyPreferencesDefaultBreathingFeedbackOffAndPreserveExistingChoices() throws {
        let defaults = freshDefaults()
        defaults.set(try JSONSerialization.data(withJSONObject: [
            "hasCompletedOnboarding": true,
            "hapticsEnabled": true,
            "appearance": "dark",
            "favoriteIDs": ["breath-natural"],
            "motionEnabled": false
        ]), forKey: "com.local.cikemindfulness.preferences.v1")
        let preferences = LocalStore(defaults: defaults).preferences
        XCTAssertFalse(preferences.breathingHapticsEnabled)
        XCTAssertTrue(preferences.hapticsEnabled)
        XCTAssertTrue(preferences.hasCompletedOnboarding)
        XCTAssertEqual(preferences.appearance, .dark)
        XCTAssertEqual(preferences.favoriteIDs, ["breath-natural"])
        XCTAssertFalse(preferences.motionEnabled)
    }

    @MainActor func testBreathingFeedbackPersistsIndependentlyAndResetDefaultsOn() {
        let defaults = freshDefaults()
        let store = LocalStore(defaults: defaults)
        XCTAssertTrue(store.preferences.breathingHapticsEnabled)
        store.preferences.hapticsEnabled = false
        store.preferences.breathingHapticsEnabled = true
        let restored = LocalStore(defaults: defaults)
        XCTAssertTrue(restored.preferences.breathingHapticsEnabled)
        XCTAssertFalse(restored.preferences.hapticsEnabled)
        restored.preferences.hapticsEnabled = true
        restored.preferences.breathingHapticsEnabled = false
        let independent = LocalStore(defaults: defaults)
        XCTAssertTrue(independent.preferences.hapticsEnabled)
        XCTAssertFalse(independent.preferences.breathingHapticsEnabled)
        independent.preferences.breathingHapticsEnabled = true
        independent.reset()
        XCTAssertTrue(LocalStore(defaults: defaults).preferences.breathingHapticsEnabled)
    }

    private func freshDefaults() -> UserDefaults {
        let suite = "BreathingHapticsPreferencesTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        addTeardownBlock { UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite) }
        return defaults
    }
}
