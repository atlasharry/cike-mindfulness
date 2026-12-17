import SwiftUI

/// Page tints are deliberately separate from model pigments. A scene keeps its
/// recognizable color even when it appears in another section of the app.
enum PageTone: Int, CaseIterable, Sendable {
    case apricot, sky, lake, clay, sage, rose, ochre
    static func section(_ index: Int) -> Self {
        switch index { case 1: .sky; case 2: .clay; case 3: .lake; default: .apricot }
    }
    static func form(_ family: PracticeFamily) -> Self {
        switch family {
        case .hands: .apricot
        case .feet: .ochre
        case .sound: .lake
        case .sight: .sage
        case .breath: .rose
        case .emotion: .sky
        }
    }

    var light: (paper: UInt32, ink: UInt32, muted: UInt32, accent: UInt32, wash: UInt32) {
        switch self {
        case .apricot: (0xFFF9F2, 0x48352B, 0x796254, 0x955637, 0xF8E6D6)
        case .sky:   (0xF4F9FE, 0x293E52, 0x526A80, 0x386E96, 0xE3EFF9)
        case .lake:    (0xF2FAF8, 0x233F43, 0x4C696B, 0x346F72, 0xDDF2EF)
        case .clay:    (0xFFFAF0, 0x433425, 0x746148, 0x8D5F25, 0xFAEACB)
        case .sage:    (0xF4FAF5, 0x253C34, 0x526D60, 0x3E735E, 0xE1F0E4)
        case .rose:    (0xFFF7F4, 0x49332E, 0x785C55, 0x955569, 0xFAE4DB)
        case .ochre:   (0xFFFAF2, 0x453729, 0x726249, 0x896132, 0xF8EACC)
        }
    }

    var night: (paper: UInt32, ink: UInt32, muted: UInt32, accent: UInt32, wash: UInt32) {
        switch self {
        case .apricot: (0x2C2825, 0xFFF5EA, 0xD6C4B5, 0xF1C39F, 0x493A31)
        case .sky:   (0x222C36, 0xF1F7FF, 0xC4D4E1, 0xAED7F5, 0x34475C)
        case .lake:    (0x1D2E30, 0xE9F9F7, 0xBDD6D5, 0xA5DCD8, 0x314849)
        case .clay:    (0x302A23, 0xFFF5E3, 0xDCC7A8, 0xF1CF99, 0x4B3C2B)
        case .sage:    (0x1E2E2B, 0xECF8EF, 0xB5CEC1, 0xACD7BF, 0x314C3D)
        case .rose:    (0x302625, 0xFFF2EC, 0xDEBFB8, 0xFAC1AE, 0x4A3735)
        case .ochre:   (0x2F2922, 0xFAEFDA, 0xD8C8B2, 0xEDC999, 0x4B3D2C)
        }
    }
}
extension EnvironmentValues {
    @Entry var pageTone: PageTone = .apricot
}

struct PaperPalette {
    let dark: Bool
    let tone: PageTone
    init(_ scheme: ColorScheme, _ tone: PageTone = .apricot) {
        dark = scheme == .dark
        self.tone = tone
    }
    private var pigments: (paper: UInt32, ink: UInt32, muted: UInt32, accent: UInt32, wash: UInt32) {
        dark ? tone.night : tone.light
    }
    var ground: Color { Color(hex: pigments.paper) }
    var raised: Color { dark ? Color(hex: pigments.wash).opacity(0.86) : .white.opacity(0.87) }
    var ink: Color { Color(hex: pigments.ink) }
    var secondary: Color { Color(hex: pigments.muted) }
    var accent: Color { Color(hex: pigments.accent) }
    var onAccent: Color { dark ? Color(hex: 0x251F22) : .white }
    var moss: Color { accent }
    var line: Color { ink.opacity(dark ? 0.17 : 0.12) }
    var wash: Color { Color(hex: pigments.wash) }
    var quiet: Color { secondary }
}

extension Font {
    static func reading(_ size: CGFloat, relativeTo style: TextStyle = .title) -> Font {
        .custom("CikeReading", size: size, relativeTo: style)
    }
}

struct TideMark: View {
    var body: some View {
        Canvas { context, size in
            let w = size.width
            context.translateBy(x: w / 2, y: size.height / 2)
            for i in 0..<4 {
                var ring = context
                ring.rotate(by: .degrees(14 + 23 * Double(i)))
                ring.stroke(Path(ellipseIn: CGRect(x: -w * 0.42, y: -w * 0.29, width: w * 0.84, height: w * 0.58)),
                            with: .foreground, lineWidth: max(0.7, w * 0.032))
            }
        }.aspectRatio(1, contentMode: .fit).accessibilityHidden(true)
    }
}

struct PrimaryButton: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    let title: String
    var symbol: String = ""
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if !symbol.isEmpty { Image(systemName: symbol).font(.subheadline.bold()).accessibilityHidden(true) }
                Text(title).tracking(1)
            }
            .font(.body.weight(.medium))
            .foregroundStyle(PaperPalette(scheme, tone).onAccent)
            .padding(.horizontal, 8)
            .frame(minHeight: 28)
        }
        .buttonStyle(FastPressStyle(surface: .accent))
    }
}

enum InteractionMotion {
    // Retire outgoing glyphs promptly so consecutive Chinese lines are
    // never superimposed for the full duration of a landscape transition.
    static let replacingText = AnyTransition.asymmetric(
        insertion: .opacity.combined(with: .offset(y: 4)).animation(.easeOut(duration: 0.22)),
        removal: .opacity.animation(.easeOut(duration: 0.06))
    )
    static let press = Animation.spring(duration: 0.23, bounce: 0.08)
    static let reading = Animation.smooth(duration: 0.35)
    static let selection = Animation.spring(duration: 0.48, bounce: 0.18)
    static let list = Animation.spring(duration: 0.34, bounce: 0.08)
}

extension EnvironmentValues {
    @Entry var animateInteractions = true
}

struct FastPressStyle: ButtonStyle {
    enum Surface { case plain, accent, tinted }
    var surface: Surface = .plain
    var pressedScale: CGFloat = 0.956
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.animateInteractions) private var animate
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let opacity = isEnabled ? (configuration.isPressed ? 0.74 : 1.0) : 0.45
        let scale: CGFloat = configuration.isPressed && animate && !reduceMotion ? pressedScale : 1
        return configuration.label
            .padding(.horizontal, surface == .plain ? 0 : 20)
            .padding(.vertical, surface == .accent ? 13 : surface == .tinted ? 8 : 0)
            .frame(minHeight: surface == .plain ? nil : 44)
            .background {
                if surface == .accent {
                    Capsule().fill(PaperPalette(scheme, tone).accent)

                } else if surface == .tinted {
                    Capsule().fill(PaperPalette(scheme, tone).accent.opacity(scheme == .dark ? 0.16 : 0.09))
                }
            }
            .opacity(opacity).scaleEffect(scale)
            .animation(animate && !reduceMotion ? InteractionMotion.press : nil, value: configuration.isPressed)
            .contentShape(Rectangle())
    }
}

struct RoundAction: View {
    var symbol: String
    var title: String
    var filled = false
    var action: () -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    @Environment(\.animateInteractions) private var animate
    @Environment(\.accessibilityReduceMotion) private var reduced
    var body: some View {
        let palette = PaperPalette(scheme, tone)
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 19, weight: .regular))
                .contentTransition(reduced || !animate ? .identity : .symbolEffect(.replace))
                .frame(width: 46, height: 46)
                .foregroundStyle(filled ? palette.accent : palette.ink)
                .background(filled ? palette.wash : .clear, in: Circle())
        }
        .buttonStyle(FastPressStyle(pressedScale: 0.89))
        .accessibilityLabel(title)
    }
}

struct ReadingBlock: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    let title: String
    let text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline).foregroundStyle(PaperPalette(scheme, tone).ink)
                .accessibilityAddTraits(.isHeader)
            Text(text).font(.body).lineSpacing(6)
                .foregroundStyle(PaperPalette(scheme, tone).secondary)
                .fixedSize(horizontal: false, vertical: true)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct InvitationText: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    @Environment(\.dynamicTypeSize) private var typeSize
    let anchor: String
    let support: String
    var anchorID = "invitation.anchor"
    var supportID = "invitation.support"
    var body: some View {
        VStack(spacing: 14) {
            BalancedText(anchor)
                .font(.reading(22, relativeTo: .title2))
                .lineSpacing(7)
                .foregroundStyle(PaperPalette(scheme, tone).ink)
                .accessibilityIdentifier(anchorID)
            if !support.isEmpty {
                BalancedText(support)
                    .font(.callout)
                    .lineSpacing(5)
                    .foregroundStyle(PaperPalette(scheme, tone).secondary)
                    .accessibilityIdentifier(supportID)
            }
        }
        .multilineTextAlignment(typeSize.isAccessibilitySize ? .leading : .center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: typeSize.isAccessibilitySize ? .leading : .center)
    }
}

/// Prefer intact Chinese phrases when two lines fit. Dynamic Type can always
/// fall back to the native paragraph layout without clipping or scaling.
struct BalancedText: View {
    private let original: String
    private let wrapped: String?

    init(_ text: String) {
        original = text
        let chars = Array(text)
        let middle = chars.count / 2
        let breaks = chars.indices.filter { i in
            "，。？！；：".contains(chars[i]) && min(i + 1, chars.count - i - 1) * 3 >= chars.count
        }
        if let split = breaks.min(by: { abs($0 + 1 - middle) < abs($1 + 1 - middle) }),
           !text.contains("\n") {
            wrapped = String(chars[...split]) + "\n" + String(chars[(split + 1)...])
        } else {
            wrapped = nil
        }
    }

    var body: some View {
        if let wrapped {
            ViewThatFits(in: .horizontal) {
                Text(original).fixedSize()
                Text(wrapped).accessibilityLabel(original).fixedSize()
                Text(original)
            }
        } else {
            Text(original)
        }
    }
}
