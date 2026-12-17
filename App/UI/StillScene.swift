import SwiftUI

extension ReliefFrame.Scene {
    init(sound: Ambience?) {
        switch sound {
        case nil: self = .stillWater
        case .rain: self = .rain
        case .shore: self = .tide
        case .forest: self = .reeds
        }
    }
}

/// The preview and the sit render the same geometry. Drag to move the surface.
/// The always-available focus button is the equivalent of a tap during a sit.
struct StillScene: View {
    let sound: Ambience?
    let animated: Bool
    let interactive: Bool
    let haptics: TouchStrength?
    var tap: (() -> Void)?
    var body: some View {
        PresenceField(scene: .init(sound: sound), animated: animated, interactive: interactive,
                      haptics: haptics, tap: tap, label: sound?.title ?? "静水")
            .accessibilityIdentifier("sit.art")
            .accessibilityHidden(tap == nil)
    }
}
