import ActivityKit
import Foundation

struct MindfulnessAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var invitation: String
        var practiceID: String
    }

    let sessionID: UUID
    let startedAt: Date
    let endsAt: Date
}
