import Foundation
import XCTest
@testable import NowMindfulCore

final class LocalStoreTests: XCTestCase {
    @MainActor func testPreferencesPersistAcrossStoreInstances() throws {
        let defaults = freshDefaults()
        let store = LocalStore(defaults: defaults)
        XCTAssertFalse(store.preferences.hasCompletedOnboarding)
        XCTAssertFalse(store.preferences.hapticsEnabled)
        XCTAssertEqual(store.preferences.appearance, .system)
        store.preferences.hasCompletedOnboarding = true
        store.preferences.hapticsEnabled = true
        store.preferences.appearance = .dark
        store.preferences.favoriteIDs.insert("hands-contact")
        let loaded = LocalStore(defaults: defaults)
        XCTAssertTrue(loaded.preferences.hasCompletedOnboarding)
        XCTAssertTrue(loaded.preferences.hapticsEnabled)
        XCTAssertEqual(loaded.preferences.appearance, .dark)
        XCTAssertEqual(loaded.preferences.favoriteIDs, ["hands-contact"])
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
    private func freshDefaults() -> UserDefaults {
        let suite = "NowMindfulCoreTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        addTeardownBlock { UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite) }
        return defaults
    }
}
