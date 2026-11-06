import SwiftUI

/// UI surfaces stay neutral; the light field owns the expressive color.
struct PaperPalette {
    let dark: Bool
    init(_ scheme: ColorScheme) { dark = scheme == .dark }
    var ground: Color { dark ? Color(hex: 0x111A25) : Color(hex: 0xF4F6F8) }
    var raised: Color { dark ? Color(hex: 0x1C2937) : .white }
    var ink: Color { dark ? Color(hex: 0xE8EFF5) : Color(hex: 0x243345) }
    var secondary: Color { dark ? Color(hex: 0xAABAC9) : Color(hex: 0x5C6C7D) }
    var accent: Color { Color("AccentColor") }
    var onAccent: Color { dark ? Color(hex: 0x243345) : .white }
    // Kept for the artwork adapter and existing guide call sites.
    var moss: Color { accent }
    var clay: Color { dark ? Color(hex: 0xDBB286) : Color(hex: 0x966B43) }
}

private extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 255) / 255,
                  green: Double((hex >> 8) & 255) / 255,
                  blue: Double(hex & 255) / 255, opacity: 1)
    }
}

struct PrimaryButton: View {
    @Environment(\.colorScheme) private var scheme
    let title: String
    var symbol: String = ""
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Text(title)
                if !symbol.isEmpty { Image(systemName: symbol) }
            }
            .font(.headline)
            .foregroundStyle(PaperPalette(scheme).onAccent)
            .padding(.horizontal, 8)
            .frame(minHeight: 32)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
    }
}

struct ReadingBlock: View {
    @Environment(\.colorScheme) private var scheme
    let title: String
    let text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline).foregroundStyle(PaperPalette(scheme).ink)
            Text(text).font(.body).lineSpacing(6)
                .foregroundStyle(PaperPalette(scheme).secondary)
                .fixedSize(horizontal: false, vertical: true)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A stable, readable zone; the decorative field cannot cross through the text.
struct InvitationText: View {
    @Environment(\.colorScheme) private var scheme
    let anchor: String
    let support: String
    var anchorID = "invitation.anchor"
    var supportID = "invitation.support"
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(anchor)
                .font(.title2.weight(.regular))
                .lineSpacing(7)
                .foregroundStyle(PaperPalette(scheme).ink)
                .accessibilityIdentifier(anchorID)
            Text(support)
                .font(.body)
                .lineSpacing(6)
                .foregroundStyle(PaperPalette(scheme).secondary)
                .accessibilityIdentifier(supportID)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
