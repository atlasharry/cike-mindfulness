import ActivityKit
import Foundation
import Foundation

struct MindfulnessAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var invitation: String
        var practiceID: String

        // Empty is not a valid practice identifier. Keep the original schema
        // so already pinned invitations continue to work after an upgrade.
        static let quickReturn = Self(invitation: "回到正念", practiceID: "")
        var destination: URL {
            (practiceID.isEmpty ? AppRoute.now : .practice(practiceID)).url
        }
    }

    let sessionID: UUID
    let startedAt: Date
    let endsAt: Date
}
