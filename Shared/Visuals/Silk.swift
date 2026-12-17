import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 255) / 255,
                  green: Double((hex >> 8) & 255) / 255,
                  blue: Double(hex & 255) / 255, opacity: 1)
    }
}

/// All six motifs use the same ink. Only the folds and their movement change.
struct SilkInk {
    let night: Bool
    var warmScene: Bool = false
    var paper: Color { Color(hex: night ? 0x232B32 : 0xFBFAF5) }
    var deep: Color { Color(hex: warmScene ? (night ? 0xFFD2B5 : 0x9B6044) : (night ? 0xBBDDEB : 0x437B91)) }
    var middle: Color { Color(hex: warmScene ? (night ? 0xC49275 : 0xD8997B) : (night ? 0x79AAA9 : 0x7AB4C2)) }
    var pale: Color { Color(hex: warmScene ? (night ? 0xA2725D : 0xF6D8BF) : (night ? 0x527C87 : 0xBBDBE6)) }
    var milk: Color { Color(hex: night ? 0xF6F5EC : 0xFFFFFA) }
}

/// The preview is an offline render of the same geometry and light. Lists and
/// WidgetKit never create a Metal device or subscribe to an animation clock.
struct FormStill: View {
    let family: PracticeFamily
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Image("Form-" + family.rawValue + (scheme == .dark ? "-night" : "-day"))
            .resizable()
            .renderingMode(.original)
            .interpolation(.high)
            .scaledToFit()
            .scaleEffect(1.12)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
