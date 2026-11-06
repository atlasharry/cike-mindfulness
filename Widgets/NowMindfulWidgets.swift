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
        .description("在锁屏上留一句小小的邀请。每天四个时段安排内容，由系统刷新。")
        .supportedFamilies([.accessoryRectangular, .accessoryInline])
    }
}

struct InvitationWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: InvitationEntry

    var body: some View {
        if family == .accessoryInline {
            Label(entry.practice.invitation, systemImage: entry.practice.family.symbol)
                .accessibilityLabel("此刻正念，\(entry.practice.invitation)，打开练习")
        } else {
            VStack(alignment: .leading, spacing: 4) {
                Label("此刻正念", systemImage: entry.practice.family.symbol)
                    .font(.caption.weight(.medium))
                    .widgetAccentable()
                Text(entry.practice.invitation)
                    .font(.headline)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("此刻正念，\(entry.practice.invitation)，\(entry.practice.durationSeconds)秒练习")
            .accessibilityHint("轻点打开这一项练习")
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
                    Image(systemName: "leaf")
                        .font(.title3)
                        .foregroundStyle(.white)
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
                            .font(.headline)
                            .foregroundStyle(.white)
                            .lineLimit(2)
                        HStack {
                            Text(context.isStale ? "随时回来坐一会儿" : "轻点，留意这一刻")
                            Spacer(minLength: 8)
                            if !context.isStale {
                                HStack(spacing: 2) {
                                    Text("至")
                                    Text(context.attributes.endsAt, style: .time)
                                }
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.75))
                    }
                    .padding(.bottom, 4)
                }
            } compactLeading: {
                Image(systemName: "leaf")
                    .foregroundStyle(.white)
                    .accessibilityLabel("此刻正念陪伴")
            } compactTrailing: {
                Text("此刻")
                    .font(.caption2)
                    .foregroundStyle(.white)
            } minimal: {
                Image(systemName: "leaf")
                    .foregroundStyle(.white)
                    .accessibilityLabel("此刻正念陪伴")
            }
            .widgetURL(AppRoute.practice(context.state.practiceID).url)
            .keylineTint(.white.opacity(0.65))
        }
    }
}

struct CompanionLockScreenView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    let context: ActivityViewContext<MindfulnessAttributes>

    private var ground: Color {
        colorScheme == .dark ? Color(red: 0.082, green: 0.114, blue: 0.098)
            : Color(red: 0.961, green: 0.953, blue: 0.922)
    }

    private var ink: Color {
        colorScheme == .dark ? Color(red: 0.941, green: 0.941, blue: 0.898)
            : Color(red: 0.145, green: 0.180, blue: 0.157)
    }

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            Image(systemName: "leaf")
                .font(.title2.weight(.light))
                .frame(width: 32)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text("此刻正念")
                    .font(.caption)
                Text(context.isStale ? "这一段陪伴已结束" : context.state.invitation)
                    .font(.headline)
                    .lineLimit(2)
                if context.isStale {
                    Text("随时回来坐一会儿")
                        .font(.caption)
                } else {
                    HStack(spacing: 3) {
                        Text("陪伴至")
                        Text(context.attributes.endsAt, style: .time)
                        Text("· 轻点练习")
                    }
                    .font(.caption)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .foregroundStyle(ink)
        .opacity(isLuminanceReduced ? 0.85 : 1)
        .activityBackgroundTint(ground)
        .accessibilityElement(children: .combine)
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
