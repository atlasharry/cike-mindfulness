import Foundation
import XCTest
@testable import NowMindfulCore

final class LocalStoreTests: XCTestCase {
    func testTouchStrengthSurvivesMutingButDoesNotControlBreathRhythm() throws {
        var preferences = try JSONDecoder().decode(UserPreferences.self, from: Data(#"{"hapticsEnabled":true}"#.utf8))
        XCTAssertEqual(preferences.surfaceFeedback, .balanced)
        preferences.touchStrength = .distinct
        preferences.breathingHapticsEnabled = true
        preferences.hapticsEnabled = false
        let saved = try JSONEncoder().encode(preferences)
        var restored = try JSONDecoder().decode(UserPreferences.self, from: saved)
        XCTAssertNil(restored.surfaceFeedback)
        XCTAssertTrue(restored.breathingHapticsEnabled)
        restored.hapticsEnabled = true
        XCTAssertEqual(restored.surfaceFeedback, .distinct)
    }

    @MainActor func testPreferencesPersistAcrossStoreInstances() throws {
        let defaults = freshDefaults()
        let store = LocalStore(defaults: defaults)
        XCTAssertFalse(store.preferences.hasCompletedOnboarding)
        XCTAssertTrue(store.preferences.hapticsEnabled)
        XCTAssertEqual(store.preferences.appearance, .system)
        store.preferences.hasCompletedOnboarding = true
        store.preferences.hapticsEnabled = false
        store.preferences.appearance = .dark
        store.preferences.favoriteIDs.insert("hands-contact")
        let loaded = LocalStore(defaults: defaults)
        XCTAssertTrue(loaded.preferences.hasCompletedOnboarding)
        XCTAssertFalse(loaded.preferences.hapticsEnabled)
        XCTAssertEqual(loaded.preferences.appearance, .dark)
        XCTAssertEqual(loaded.preferences.favoriteIDs, ["hands-contact"])
    }
    @MainActor func testUnreadableAppearanceKeepsFavoritesAndMotionChoiceAcrossSaves() throws {
        let defaults = freshDefaults()
        let key = "com.local.cikemindfulness.preferences.v1"
        let saved: [String: Any] = [
            "appearance": "unknown-mode",
            "favoriteIDs": ["sight-color"],
            "hasCompletedOnboarding": true,
            "hapticsEnabled": true,
            "motionEnabled": false
        ]
        defaults.set(try JSONSerialization.data(withJSONObject: saved), forKey: key)

        let store = LocalStore(defaults: defaults)
        XCTAssertEqual(store.preferences.appearance, .system)
        XCTAssertEqual(store.preferences.favoriteIDs, ["sight-color"])
        XCTAssertTrue(store.preferences.hasCompletedOnboarding)
        XCTAssertTrue(store.preferences.hapticsEnabled)
        XCTAssertFalse(store.preferences.motionEnabled)
        XCTAssertFalse(store.preferences.breathingHapticsEnabled)

        store.preferences.appearance = .light
        let reloaded = LocalStore(defaults: defaults).preferences
        XCTAssertEqual(reloaded.favoriteIDs, ["sight-color"])
        XCTAssertFalse(reloaded.motionEnabled)
        XCTAssertEqual(reloaded.appearance, .light)
    }

    @MainActor func testDamagedFavoriteEntriesKeepReadableIDsAndIndependentPreferences() throws {
        let defaults = freshDefaults()
        let ids: [Any] = ["hands-contact", NSNull(), 41, "sight-color", "hands-contact"]
        let saved: [String: Any] = [
            "favoriteIDs": ids,
            "appearance": "dark",
            "breathingHapticsEnabled": true,
            "hapticsEnabled": "invalid"
        ]
        defaults.set(try JSONSerialization.data(withJSONObject: saved),
                     forKey: "com.local.cikemindfulness.preferences.v1")

        let restored = LocalStore(defaults: defaults).preferences
        XCTAssertEqual(restored.favoriteIDs, ["hands-contact", "sight-color"])
        XCTAssertEqual(restored.appearance, .dark)
        XCTAssertTrue(restored.breathingHapticsEnabled)
        XCTAssertFalse(restored.hapticsEnabled)
        XCTAssertFalse(restored.hasCompletedOnboarding)
        XCTAssertTrue(restored.motionEnabled)
    }

    @MainActor func testAppendIsIdempotentAndRetainsLatestHundred() {
        let defaults = freshDefaults()
        let store = LocalStore(defaults: defaults)
        let records = (0..<105).map { index in PracticeRecord(id: UUID(), practiceID: "hands-contact", date: Date(timeIntervalSince1970: Double(index)), durationSeconds: 30, completed: true) }
        records.forEach { store.append($0) }
        store.append(records.last!)
        XCTAssertEqual(store.records, Array(records.suffix(100)))
        XCTAssertEqual(LocalStore(defaults: defaults).records, Array(records.suffix(100)))
    }
    @MainActor func testDeletingOneVisitByIDPreservesOtherVisitsAndFavorites() {
        let defaults = freshDefaults()
        let store = LocalStore(defaults: defaults)
        store.preferences.favoriteIDs = ["hands-contact"]
        let older = PracticeRecord(practiceID: "hands-contact", date: Date(timeIntervalSince1970: 1),
                                   durationSeconds: 30, completed: true)
        let newer = PracticeRecord.opened(practiceID: "hands-contact", at: Date(timeIntervalSince1970: 2))
        store.append(older)
        store.append(newer)
        store.removeRecord(id: older.id)
        store.removeRecord(id: older.id)
        store.removeRecord(id: UUID())
        XCTAssertEqual(store.records, [newer])

        let restored = LocalStore(defaults: defaults)
        XCTAssertEqual(restored.records, [newer])
        XCTAssertEqual(restored.preferences.favoriteIDs, ["hands-contact"])
        restored.removeRecord(id: newer.id)
        XCTAssertTrue(LocalStore(defaults: defaults).records.isEmpty)
        XCTAssertEqual(LocalStore(defaults: defaults).preferences.favoriteIDs, ["hands-contact"])
    }

    @MainActor func testClearHistoryPreservesPreferencesAndUnrelatedDefaults() {
        let defaults = freshDefaults()
        defaults.set("keep", forKey: "other.application")
        let store = LocalStore(defaults: defaults)
        store.preferences.favoriteIDs = ["hands-contact"]
        store.append(PracticeRecord(practiceID: "hands-contact", date: Date(), durationSeconds: 4, completed: false))
        store.clearHistory()
        XCTAssertTrue(LocalStore(defaults: defaults).records.isEmpty)
        XCTAssertEqual(store.preferences.favoriteIDs, ["hands-contact"])
        XCTAssertEqual(defaults.string(forKey: "other.application"), "keep")
        store.reset()
        XCTAssertTrue(LocalStore(defaults: defaults).preferences.favoriteIDs.isEmpty)
        XCTAssertEqual(defaults.string(forKey: "other.application"), "keep")
    }
    @MainActor func testCorruptionRecoversOnlyAffectedNamespace() {
        let defaults = freshDefaults()
        defaults.set("keep", forKey: "other.application")
        let store = LocalStore(defaults: defaults)
        store.preferences.favoriteIDs = ["hands-contact"]
        store.append(PracticeRecord(practiceID: "hands-contact", date: Date(), durationSeconds: 4, completed: false))
        let keys = defaults.dictionaryRepresentation().keys.filter { $0.hasPrefix("com.local.cikemindfulness.") }
        XCTAssertEqual(keys.count, 2)
        for key in keys { defaults.set(Data("broken".utf8), forKey: key) }
        let recovered = LocalStore(defaults: defaults)
        XCTAssertTrue(recovered.records.isEmpty)
        XCTAssertTrue(recovered.preferences.favoriteIDs.isEmpty)
        XCTAssertEqual(defaults.string(forKey: "other.application"), "keep")
        recovered.preferences.appearance = .light
        XCTAssertEqual(LocalStore(defaults: defaults).preferences.appearance, .light)
    }
    @MainActor func testDamagedHistoryRowPreservesOtherVisitsAndRepairsStoredArray() throws {
        let defaults = freshDefaults()
        let historyKey = "com.local.cikemindfulness.records.v1"
        let legacy = PracticeRecord(practiceID: "hands-contact", date: Date(timeIntervalSince1970: 1),
                                    durationSeconds: 7, completed: false)
        let opened = PracticeRecord.opened(practiceID: "sight-color", at: Date(timeIntervalSince1970: 2))
        let data = try JSONEncoder().encode([legacy, opened])
        let rows = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [[String: Any]])
        var damaged = rows[0]
        damaged["id"] = "invalid-uuid"
        let mixed: [Any] = [NSNull(), rows[0], damaged, rows[1], "invalid-record"]
        defaults.set(try JSONSerialization.data(withJSONObject: mixed), forKey: historyKey)

        let recovered = LocalStore(defaults: defaults)
        XCTAssertEqual(recovered.records, [legacy, opened])
        let repaired = try XCTUnwrap(defaults.data(forKey: historyKey))
        XCTAssertEqual(try JSONDecoder().decode([PracticeRecord].self, from: repaired), [legacy, opened])
    }
    private func freshDefaults() -> UserDefaults {
        let suite = "NowMindfulCoreTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        addTeardownBlock { UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite) }
        return defaults
    }
}
