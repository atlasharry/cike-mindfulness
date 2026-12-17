import AppIntents
import SwiftUI
import WidgetKit

/// Extension-local only. Both Home Screen sizes share a single temporary
/// selection. They never need an App Group, user history, or an app launch.
enum HomeWidgetChoice {
    private static let key = "cike.homeWidget.choice.v1"

    static func read() -> WidgetInvitation? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(WidgetInvitation.self, from: data)
    }

    static func advance(at now: Date) {
        guard let catalog = try? PracticeCatalog.load(),
              let next = WidgetInvitation.next(after: read(), in: catalog, at: now),
              let bytes = try? JSONEncoder().encode(next) else { return }
        UserDefaults.standard.set(bytes, forKey: key)
    }
}

/// Only the widget extension owns this intent so the state written here is
/// read by its own timeline provider, even if the app is already running.
struct AnotherInvitationIntent: AppIntent {
    static let title: LocalizedStringResource = "换一句"
    static let isDiscoverable = false
    @MainActor func perform() async throws -> some IntentResult {
        HomeWidgetChoice.advance(at: Date())
        return .result()
    }
}

struct HomeInvitationWidget: Widget {
    let kind = "HomeInvitation"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: InvitationProvider(onHomeScreen: true)) { entry in
            HomeInvitationCard(entry: entry)
                .widgetURL(AppRoute.practice(entry.practice.id).url)
        }
        .configurationDisplayName("此刻的一句话")
        .description("留一句提示在主屏幕。轻点换一句，也可以点文字打开练习。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct HomeInvitationCard: View {
    let entry: InvitationEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    @Environment(\.widgetRenderingMode) private var mode
    @Environment(\.showsWidgetContainerBackground) private var showsBackground

    private var medium: Bool { family == .systemMedium }
    private var colors: SilkInk { SilkInk(night: scheme == .dark) }
    private var ink: Color {
        guard mode == .fullColor && showsBackground else { return .primary }
        return scheme == .dark ? Color(hex: 0xEBEDE8) : Color(hex: 0x252B28)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if medium {
                Text(entry.practice.title).accessibilityIdentifier("widget.title")
                    .font(.subheadline.weight(.regular)).lineLimit(1)
                    .foregroundStyle(ink.opacity(0.72))
                    .padding(.bottom, 7)
            }
            Text(entry.practice.invitation)
                .font(medium ? .title3.weight(.medium) : .body.weight(.medium))
                .padding(.trailing, medium ? 86 : 0)
                .lineSpacing(2)
                .lineLimit(medium ? 2 : 3)
                .minimumScaleFactor(0.79)
                .invalidatableContent()
                .accessibilityHint("轻点打开这条练习")
                .accessibilityIdentifier("widget.invitation")
            Spacer(minLength: 4)
            if entry.canChange {
                HStack(spacing: 0) {
                    if !medium { Spacer(minLength: 0) }
                    Button(intent: AnotherInvitationIntent()) {
                        HStack(spacing: 5) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 16, weight: .medium)).accessibilityHidden(true)
                            if medium { Text("换一句").font(.subheadline.weight(.medium)) }
                        }
                        .padding(.horizontal, medium ? 2 : 0)
                        .frame(minWidth: 44, minHeight: 44)
                        .background(colors.paper.opacity(0.84), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("换一句")
                    .accessibilityIdentifier("widget.next")
                    if medium { Spacer(minLength: 0) }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(ink)
        .containerBackground(for: .widget) {
            GeometryReader { space in
                let diameter = space.size.height * (medium ? 0.94 : 0.77)
                ZStack {
                    colors.paper
                    FormStill(family: entry.practice.family)
                        .frame(width: diameter, height: diameter)
                        .opacity(medium ? 0.98 : 0.88)
                        .position(x: space.size.width * (medium ? 0.83 : 0.26),
                                  y: space.size.height * (medium ? 0.58 : 0.84))
                }
            }
        }
    }
}
