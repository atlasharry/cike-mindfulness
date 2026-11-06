import Foundation

public struct PracticeRecord: Codable, Identifiable, Hashable, Sendable {
    public let id: UUID
    public let practiceID: String
    public let date: Date
    public let durationSeconds: Int
    public let completed: Bool
    public init(id: UUID = UUID(), practiceID: String, date: Date, durationSeconds: Int, completed: Bool) {
        self.id = id
        self.practiceID = practiceID
        self.date = date
        self.durationSeconds = durationSeconds
        self.completed = completed
    }
}
public enum AppAppearance: String, Codable, CaseIterable, Sendable { case system, light, dark }
public struct UserPreferences: Codable, Sendable {
    public var hasCompletedOnboarding: Bool
    public var hapticsEnabled: Bool
    public var appearance: AppAppearance
    public var favoriteIDs: Set<String>
    public init(hasCompletedOnboarding: Bool = false, hapticsEnabled: Bool = false, appearance: AppAppearance = .system, favoriteIDs: Set<String> = []) {
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.hapticsEnabled = hapticsEnabled
        self.appearance = appearance
        self.favoriteIDs = favoriteIDs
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
        let saved = Self.restore([PracticeRecord].self, key: Key.records, defaults: defaults) ?? []
        var seen: Set<UUID> = []
        // Keep the most recent append for a repeated UUID in a legacy/corrupt history array.
        self.records = Array(saved.reversed().filter { seen.insert($0.id).inserted }.prefix(100).reversed())
        if records != saved { save(records, key: Key.records) }
    }

    public func append(_ record: PracticeRecord) {
        guard !records.contains(where: { $0.id == record.id }) else { return }
        records.append(record)
        if records.count > 100 { records.removeFirst(records.count - 100) }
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
