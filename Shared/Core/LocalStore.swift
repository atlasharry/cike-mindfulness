import Foundation

public enum PracticeRecordKind: String, Codable, Hashable, Sendable {
    case legacyTimed, opened
}

public struct PracticeRecord: Codable, Identifiable, Hashable, Sendable {
    public let id: UUID
    public let practiceID: String
    public let date: Date
    public let kind: PracticeRecordKind
    /// Historical measurements only. An opened visit makes no time/completion claim.
    public let durationSeconds: Int?
    public let completed: Bool?

    public init(id: UUID = UUID(), practiceID: String, date: Date, durationSeconds: Int, completed: Bool) {
        self.id = id
        self.practiceID = practiceID
        self.date = date
        kind = .legacyTimed
        self.durationSeconds = durationSeconds
        self.completed = completed
    }

    public static func opened(id: UUID = UUID(), practiceID: String, at date: Date) -> PracticeRecord {
        PracticeRecord(id: id, practiceID: practiceID, date: date)
    }

    private init(id: UUID, practiceID: String, date: Date) {
        self.id = id
        self.practiceID = practiceID
        self.date = date
        kind = .opened
        durationSeconds = nil
        completed = nil
    }

    private enum CodingKeys: String, CodingKey {
        case id, practiceID, date, kind, durationSeconds, completed
    }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(UUID.self, forKey: .id)
        practiceID = try values.decode(String.self, forKey: .practiceID)
        date = try values.decode(Date.self, forKey: .date)
        kind = try values.decodeIfPresent(PracticeRecordKind.self, forKey: .kind) ?? .legacyTimed
        durationSeconds = kind == .legacyTimed ? try values.decodeIfPresent(Int.self, forKey: .durationSeconds) : nil
        completed = kind == .legacyTimed ? try values.decodeIfPresent(Bool.self, forKey: .completed) : nil
    }

    public func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(id, forKey: .id)
        try values.encode(practiceID, forKey: .practiceID)
        try values.encode(date, forKey: .date)
        try values.encode(kind, forKey: .kind)
        if kind == .legacyTimed {
            try values.encodeIfPresent(durationSeconds, forKey: .durationSeconds)
            try values.encodeIfPresent(completed, forKey: .completed)
        }
    }
}

/// Decode array entries independently so one damaged favorite or visit can be skipped.
private struct StoredElement<Value: Decodable>: Decodable {
    let value: Value?
    init(from decoder: Decoder) { value = try? Value(from: decoder) }
}

public enum AppAppearance: String, Codable, CaseIterable, Sendable { case system, light, dark }
public struct UserPreferences: Codable, Sendable {
    public var hasCompletedOnboarding: Bool
    public var hapticsEnabled: Bool
    public var breathingHapticsEnabled: Bool
    public var appearance: AppAppearance
    public var favoriteIDs: Set<String>
    public var motionEnabled: Bool

    public init(hasCompletedOnboarding: Bool = false, hapticsEnabled: Bool = false, appearance: AppAppearance = .system, favoriteIDs: Set<String> = [], motionEnabled: Bool = true, breathingHapticsEnabled: Bool = false) {
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.hapticsEnabled = hapticsEnabled
        self.breathingHapticsEnabled = breathingHapticsEnabled
        self.appearance = appearance
        self.favoriteIDs = favoriteIDs
        self.motionEnabled = motionEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case hasCompletedOnboarding, hapticsEnabled, breathingHapticsEnabled, appearance, favoriteIDs, motionEnabled
    }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = UserPreferences()
        func read<Value: Decodable>(_ key: CodingKeys, default fallback: Value) -> Value {
            (try? values.decode(Value.self, forKey: key)) ?? fallback
        }

        hasCompletedOnboarding = read(.hasCompletedOnboarding, default: defaults.hasCompletedOnboarding)
        hapticsEnabled = read(.hapticsEnabled, default: defaults.hapticsEnabled)
        breathingHapticsEnabled = read(.breathingHapticsEnabled, default: defaults.breathingHapticsEnabled)
        appearance = read(.appearance, default: defaults.appearance)
        motionEnabled = read(.motionEnabled, default: defaults.motionEnabled)
        let favorites = read(.favoriteIDs, default: [StoredElement<String>]())
        favoriteIDs = Set(favorites.compactMap(\.value))
    }
}
@MainActor public final class LocalStore {
    private enum Key {
        static let preferences = "com.local.cikemindfulness.preferences.v1"
        static let records = "com.local.cikemindfulness.records.v1"
    }
    private let defaults: UserDefaults
    public var preferences: UserPreferences {
        didSet { save(preferences, key: Key.preferences) }
    }
    public private(set) var records: [PracticeRecord]

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.preferences = Self.restore(UserPreferences.self, key: Key.preferences, defaults: defaults) ?? UserPreferences()
        let entries = Self.restore([StoredElement<PracticeRecord>].self, key: Key.records, defaults: defaults) ?? []
        let saved = entries.compactMap(\.value)
        var seen: Set<UUID> = []
        // Keep the most recent append for a repeated UUID in a legacy/corrupt history array.
        self.records = Array(saved.reversed().filter { seen.insert($0.id).inserted }.prefix(100).reversed())
        if records.count != entries.count { save(records, key: Key.records) }
    }

    public func append(_ record: PracticeRecord) {
        guard !records.contains(where: { $0.id == record.id }) else { return }
        records.append(record)
        if records.count > 100 { records.removeFirst(records.count - 100) }
        save(records, key: Key.records)
    }

    public func removeRecord(id: UUID) {
        guard let index = records.firstIndex(where: { $0.id == id }) else { return }
        records.remove(at: index)
        save(records, key: Key.records)
    }

    public func clearHistory() {
        records = []
        defaults.removeObject(forKey: Key.records)
    }

    public func reset() {
        preferences = UserPreferences()
        records = []
        defaults.removeObject(forKey: Key.preferences)
        defaults.removeObject(forKey: Key.records)
    }

    private func save<Value: Encodable>(_ value: Value, key: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        defaults.set(data, forKey: key)
    }

    private static func restore<Value: Decodable>(_ type: Value.Type, key: String, defaults: UserDefaults) -> Value? {
        guard defaults.object(forKey: key) != nil else { return nil }
        guard let data = defaults.data(forKey: key), let value = try? JSONDecoder().decode(type, from: data) else {
            defaults.removeObject(forKey: key)
            return nil
        }
        return value
    }
}
