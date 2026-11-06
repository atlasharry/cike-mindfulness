import ActivityKit
import SwiftUI
import WidgetKit

@main
struct NowMindfulWidgetBundle: WidgetBundle {
    var body: some Widget {
        MindfulInvitationWidget()
        MindfulnessLiveActivityWidget()
    }
}

struct InvitationEntry: TimelineEntry {
    let date: Date
    let practice: Practice
}

struct InvitationProvider: TimelineProvider {
    func placeholder(in context: Context) -> InvitationEntry {
        InvitationEntry(date: Date(), practice: PracticeCatalog.fallback.suggested(at: Date()))
    }

    func getSnapshot(in context: Context, completion: @escaping (InvitationEntry) -> Void) {
        let date = Date()
        let catalog = loadCatalog()
        completion(InvitationEntry(date: date, practice: catalog.suggested(at: date)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<InvitationEntry>) -> Void) {
        let date = Date()
        let catalog = loadCatalog()
        let entries = PracticeSchedule.moments(from: date, days: 3, catalog: catalog).map { moment in
            InvitationEntry(date: moment.date, practice: catalog.practice(id: moment.practiceID) ?? catalog.suggested(at: moment.date))
        }
        let usableEntries = entries.isEmpty
            ? [InvitationEntry(date: date, practice: catalog.suggested(at: date))]
            : entries
        // Timeline dates are civil-calendar 00/06/12/18 boundaries. WidgetKit controls
        // actual refresh; opening/unlocking the phone does not trigger a promised change.
        completion(Timeline(entries: usableEntries, policy: .atEnd))
    }

    private func loadCatalog() -> PracticeCatalog {
        (try? PracticeCatalog.load(bundle: .main)) ?? .fallback
    }
}

struct MindfulInvitationWidget: Widget {
    let kind = "MindfulInvitation"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: InvitationProvider()) { entry in
            InvitationWidgetView(entry: entry)
                .containerBackground(.clear, for: .widget)
                .widgetURL(AppRoute.practice(entry.practice.id).url)
        }
        .configurationDisplayName("此刻的邀请")
        .description("在锁屏上，留一句回到当下的提醒。")
        .supportedFamilies([.accessoryRectangular, .accessoryInline])
    }
}

struct InvitationWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: InvitationEntry

    var body: some View {
        if family == .accessoryInline {
            Label(entry.practice.invitation, systemImage: entry.practice.family.symbol)
                .accessibilityLabel("此刻正念，\(entry.practice.invitation)")
                .accessibilityHint("轻点，留在这里")
        } else {
            VStack(alignment: .leading, spacing: 4) {
                Label("此刻正念", systemImage: entry.practice.family.symbol)
                    .font(.caption.weight(.medium))
                    .widgetAccentable()
                Text(entry.practice.invitation)
                    .font(.headline.weight(.medium))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("此刻正念，\(entry.practice.invitation)")
            .accessibilityHint("轻点，留在这里")
        }
    }
}

struct MindfulnessLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: MindfulnessAttributes.self) { context in
            CompanionLockScreenView(context: context)
                .widgetURL(AppRoute.practice(context.state.practiceID).url)
                .activitySystemActionForegroundColor(.primary)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "circle.lefthalf.filled")
                        .font(.title3)
                        .foregroundStyle(Color(red: 0.655, green: 0.788, blue: 0.933))
                        .accessibilityHidden(true)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("此刻正念")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.8))
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(context.isStale ? "这一段陪伴已结束" : context.state.invitation)
                            .font(.headline.weight(.medium))
                            .foregroundStyle(.white)
                            .lineLimit(2)
                        CompanionFooter(endsAt: context.attributes.endsAt, isStale: context.isStale)
                            .foregroundStyle(.white.opacity(0.8))
                    }
                    .padding(.bottom, 4)
                }
            } compactLeading: {
                Image(systemName: "circle.lefthalf.filled")
                    .foregroundStyle(Color(red: 0.655, green: 0.788, blue: 0.933))
                    .accessibilityLabel("此刻正念陪伴")
            } compactTrailing: {
                Text("此刻")
                    .font(.caption2)
                    .foregroundStyle(.white)
            } minimal: {
                Image(systemName: "circle.lefthalf.filled")
                    .foregroundStyle(Color(red: 0.655, green: 0.788, blue: 0.933))
                    .accessibilityLabel("此刻正念陪伴")
            }
            .widgetURL(AppRoute.practice(context.state.practiceID).url)
            .keylineTint(.white.opacity(0.65))
        }
    }
}

struct CompanionLockScreenView: View {
    let context: ActivityViewContext<MindfulnessAttributes>

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            Image(systemName: "circle.lefthalf.filled")
                .font(.title2.weight(.light))
                .frame(width: 32)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text("此刻正念")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(context.isStale ? "这一段陪伴已结束" : context.state.invitation)
                    .font(.headline.weight(.medium))
                    .lineLimit(2)
                CompanionFooter(endsAt: context.attributes.endsAt, isStale: context.isStale)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .foregroundStyle(.primary)
        // Let the native host provide its contrast-aware background material.
        .activityBackgroundTint(nil)
        .accessibilityElement(children: .combine)
    }
}

/// Absolute companion end time is lifecycle context, never a practice countdown.
private struct CompanionFooter: View {
    let endsAt: Date
    let isStale: Bool

    var body: some View {
        Group {
            if isStale {
                Text("随时回来坐一会儿")
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        Text("轻点，留在这里")
                        Spacer(minLength: 8)
                        endTime
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("轻点，留在这里")
                        endTime
                    }
                }
            }
        }
        .font(.caption)
    }

    private var endTime: some View {
        HStack(spacing: 2) {
            Text("陪伴至")
            Text(endsAt, style: .time)
        }
        .fixedSize(horizontal: true, vertical: false)
    }
}

#Preview("锁屏矩形", as: .accessoryRectangular) {
    MindfulInvitationWidget()
} timeline: {
    InvitationEntry(date: .now, practice: PracticeCatalog.fallback.suggested(at: .now))
}

#Preview("锁屏单行", as: .accessoryInline) {
    MindfulInvitationWidget()
} timeline: {
    InvitationEntry(date: .now, practice: PracticeCatalog.fallback.suggested(at: .now))
}

private extension MindfulnessAttributes {
    static var previewSession: MindfulnessAttributes {
        let start = Date.now
        return MindfulnessAttributes(sessionID: UUID(), startedAt: start,
                                     endsAt: CompanionSessionPolicy.endDate(startingAt: start))
    }
    static var previewState: ContentState {
        let practice = PracticeCatalog.fallback.suggested(at: .now)
        return ContentState(invitation: practice.invitation, practiceID: practice.id)
    }
}

#Preview("陪伴锁屏", as: .content, using: MindfulnessAttributes.previewSession) {
    MindfulnessLiveActivityWidget()
} contentStates: {
    MindfulnessAttributes.previewState
}

#Preview("灵动岛紧凑", as: .dynamicIsland(.compact), using: MindfulnessAttributes.previewSession) {
    MindfulnessLiveActivityWidget()
} contentStates: {
    MindfulnessAttributes.previewState
}

#Preview("灵动岛最小", as: .dynamicIsland(.minimal), using: MindfulnessAttributes.previewSession) {
    MindfulnessLiveActivityWidget()
} contentStates: {
    MindfulnessAttributes.previewState
}

#Preview("灵动岛展开", as: .dynamicIsland(.expanded), using: MindfulnessAttributes.previewSession) {
    MindfulnessLiveActivityWidget()
} contentStates: {
    MindfulnessAttributes.previewState
}
