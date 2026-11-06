import SwiftUI

/// Compatibility for transitional callers. New surfaces select a presentation explicitly.
struct ContourField: View {
    let family: PracticeFamily
    var animated = true

    var body: some View {
        PresenceField(family: family, animated: animated)
    }
}
