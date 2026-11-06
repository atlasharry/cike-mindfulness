import Foundation

/// ActivityKit-independent recovery rules, also exercised by the core test suite.
public struct CompanionSessionSnapshot: Sendable {
    public let id: String
    public let startedAt: Date
    public let endsAt: Date
    public let isLive: Bool

    public init(id: String, startedAt: Date, endsAt: Date, isLive: Bool) {
        self.id = id
        self.startedAt = startedAt
        self.endsAt = endsAt
        self.isLive = isLive
    }
}

public enum CompanionSessionPolicy {
    public static func endDate(startingAt date: Date) -> Date {
        date.addingTimeInterval(8 * 60 * 60)
    }

    /// Never renew a recovered session. Keep only the newest unexpired session.
    public static func retainedSessionID(in sessions: [CompanionSessionSnapshot], at date: Date) -> String? {
        sessions.filter { $0.isLive && $0.endsAt > date }
            .sorted {
                if $0.startedAt == $1.startedAt { return $0.id < $1.id }
                return $0.startedAt > $1.startedAt
            }.first?.id
    }
}
