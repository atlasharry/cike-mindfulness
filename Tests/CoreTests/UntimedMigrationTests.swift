import Foundation
import XCTest
@testable import NowMindfulCore

final class UntimedMigrationTests: XCTestCase {
    func testLegacyRecordsKeepIdentityDateAndBothCompletionValues() throws {
        let id = UUID(uuidString: "B8ED915B-5B9E-42B2-9C94-02BBD7FF19AF")!
        for completed in [true, false] {
            let original: [String: Any] = ["id": id.uuidString, "practiceID": "hands-contact", "date": 123456.75, "durationSeconds": 17, "completed": completed]
            let record = try JSONDecoder().decode(PracticeRecord.self, from: JSONSerialization.data(withJSONObject: original))
            XCTAssertEqual(record.id, id)
            XCTAssertEqual(record.date, Date(timeIntervalSinceReferenceDate: 123456.75))
            XCTAssertEqual(record.durationSeconds, 17)
            XCTAssertEqual(record.completed, completed)
            let encoded = try object(record)
            XCTAssertEqual(encoded["kind"] as? String, "legacyTimed")
            XCTAssertEqual(encoded["id"] as? String, id.uuidString)
            XCTAssertEqual(encoded["date"] as? Double, 123456.75)
            XCTAssertEqual(encoded["durationSeconds"] as? Int, 17)
            XCTAssertEqual(encoded["completed"] as? Bool, completed)
        }
    }

    func testOpenedRecordDecodesAndDoesNotInventMeasurements() throws {
        let original: [String: Any] = ["id": UUID().uuidString, "practiceID": "sight-color", "date": 42.5, "kind": "opened"]
        let record = try JSONDecoder().decode(PracticeRecord.self, from: JSONSerialization.data(withJSONObject: original))
        let encoded = try object(record)
        XCTAssertEqual(encoded["kind"] as? String, "opened")
        XCTAssertNil(encoded["durationSeconds"])
        XCTAssertNil(encoded["completed"])
    }

    func testLegacyPreferencesDefaultMotionToEnabledAndKeepValues() throws {
        let legacy: [String: Any] = ["hasCompletedOnboarding": true, "hapticsEnabled": true, "appearance": "dark", "favoriteIDs": ["hands-contact", "breath-place"]]
        let decoded = try JSONDecoder().decode(UserPreferences.self, from: JSONSerialization.data(withJSONObject: legacy))
        XCTAssertTrue(decoded.hasCompletedOnboarding)
        XCTAssertTrue(decoded.hapticsEnabled)
        XCTAssertEqual(decoded.appearance, .dark)
        XCTAssertEqual(decoded.favoriteIDs, ["hands-contact", "breath-place"])
        XCTAssertEqual(try object(decoded)["motionEnabled"] as? Bool, true)
    }

    func testExplicitMotionChoiceSurvivesRoundTrip() throws {
        var preferences = UserPreferences()
        XCTAssertTrue(preferences.motionEnabled)
        preferences.motionEnabled = false
        let restored = try JSONDecoder().decode(UserPreferences.self, from: JSONEncoder().encode(preferences))
        XCTAssertFalse(restored.motionEnabled)
    }

    @MainActor func testMixedHistoryMigratesInPlaceAndClearRemovesAllRecordsButKeepsFavorites() throws {
        let suite = "UntimedMigrationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let historyKey = "com.local.cikemindfulness.records.v1"
        let legacy: [[String: Any]] = [
            ["id": "4029A742-5285-4424-954A-5DC82615851D", "practiceID": "hands-contact", "date": 1.25, "durationSeconds": 30, "completed": true],
            ["id": "672EF4D4-75D7-49B6-91F8-F17AE50E7811", "practiceID": "breath-place", "date": 2.75, "durationSeconds": 3, "completed": false]
        ]
        defaults.set(try JSONSerialization.data(withJSONObject: legacy), forKey: historyKey)
        let store = LocalStore(defaults: defaults)
        let originals = store.records
        XCTAssertEqual(originals.map(\.kind), [.legacyTimed, .legacyTimed])
        XCTAssertEqual(originals.map(\.completed), [true, false])
        XCTAssertEqual(originals.map(\.durationSeconds), [30, 3])
        store.preferences.favoriteIDs = ["hands-contact"]
        store.preferences.motionEnabled = false
        let opened = PracticeRecord.opened(practiceID: "sight-color", at: Date(timeIntervalSinceReferenceDate: 3.125))
        store.append(opened)
        store.append(opened)
        let restored = LocalStore(defaults: defaults)
        XCTAssertEqual(restored.records, originals + [opened])
        XCTAssertFalse(restored.preferences.motionEnabled)
        let stored = try XCTUnwrap(defaults.data(forKey: historyKey))
        let encoded = try XCTUnwrap(JSONSerialization.jsonObject(with: stored) as? [[String: Any]])
        XCTAssertEqual(encoded.last?["kind"] as? String, "opened")
        XCTAssertNil(encoded.last?["durationSeconds"])
        XCTAssertNil(encoded.last?["completed"])
        restored.clearHistory()
        XCTAssertNil(defaults.object(forKey: historyKey))
        let cleared = LocalStore(defaults: defaults)
        XCTAssertTrue(cleared.records.isEmpty)
        XCTAssertEqual(cleared.preferences.favoriteIDs, ["hands-contact"])
        XCTAssertFalse(cleared.preferences.motionEnabled)
    }

    @MainActor func testMixedHistoryKeepsLastDuplicateAndBoundsOpenedVisits() throws {
        let suite = "UntimedBoundTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let repeatedID = UUID()
        let first = PracticeRecord(id: repeatedID, practiceID: "hands-contact", date: Date(timeIntervalSince1970: 1), durationSeconds: 1, completed: false)
        let replacement = PracticeRecord(id: repeatedID, practiceID: "hands-contact", date: Date(timeIntervalSince1970: 2), durationSeconds: 30, completed: true)
        defaults.set(try JSONEncoder().encode([first, replacement]), forKey: "com.local.cikemindfulness.records.v1")
        let store = LocalStore(defaults: defaults)
        XCTAssertEqual(store.records, [replacement])
        let visits = (0..<105).map { PracticeRecord.opened(practiceID: "sight-color", at: Date(timeIntervalSince1970: Double($0))) }
        visits.forEach(store.append)
        XCTAssertEqual(store.records, Array(visits.suffix(100)))
        XCTAssertEqual(LocalStore(defaults: defaults).records, Array(visits.suffix(100)))
    }

    private func object<T: Encodable>(_ value: T) throws -> [String: Any] {
        try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(value)) as? [String: Any])
    }
}
