import SwiftUI

struct PaperPalette {
    let dark: Bool
    init(_ scheme: ColorScheme) { dark = scheme == .dark }
    var ground: Color { dark ? Color(red: 0.082, green: 0.114, blue: 0.098) : Color(red: 0.961, green: 0.953, blue: 0.922) }
    var raised: Color { dark ? Color(red: 0.125, green: 0.169, blue: 0.141) : Color(red: 1, green: 0.996, blue: 0.973) }
    var ink: Color { dark ? Color(red: 0.941, green: 0.941, blue: 0.898) : Color(red: 0.145, green: 0.18, blue: 0.157) }
    var secondary: Color { dark ? Color(red: 0.722, green: 0.769, blue: 0.722) : Color(red: 0.349, green: 0.4, blue: 0.357) }
    var moss: Color { dark ? Color(red: 0.694, green: 0.78, blue: 0.682) : Color(red: 0.267, green: 0.373, blue: 0.302) }
    var clay: Color { dark ? Color(red: 0.82, green: 0.678, blue: 0.569) : Color(red: 0.596, green: 0.42, blue: 0.314) }
}

struct PrimaryButton: View {
    @Environment(\.colorScheme) private var scheme
    let title: String
    var symbol: String = "arrow.right"
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack {
                Text(title).font(.headline)
                Spacer(minLength: 16)
                Image(systemName: symbol).font(.body.weight(.medium))
            }
            .padding(.horizontal, 20).padding(.vertical, 18)
            .frame(minHeight: 56)
            .foregroundStyle(PaperPalette(scheme).ground)
            .background(PaperPalette(scheme).moss, in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}

struct ReadingBlock: View {
    @Environment(\.colorScheme) private var scheme
    let title: String
    let text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.title3.weight(.semibold))
            Text(text).font(.body).lineSpacing(6).foregroundStyle(PaperPalette(scheme).secondary)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
