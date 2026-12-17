import ActivityKit
import SwiftUI
import WidgetKit

@main
struct NowMindfulWidgetBundle: WidgetBundle {
    var body: some Widget {
        MindfulInvitationWidget()
        HomeInvitationWidget()
        MindfulnessLiveActivityWidget()
    }
}

struct InvitationEntry: TimelineEntry {
    let date: Date
    let practice: Practice
    var canChange = false
}

struct InvitationProvider: TimelineProvider {
    var onHomeScreen = false

    private func entry(at date: Date, in catalog: PracticeCatalog, choice: WidgetInvitation?,
                       scheduled: Practice? = nil) -> InvitationEntry {
        let practice = choice?.resolve(in: catalog, at: date) ?? scheduled ?? catalog.suggested(at: date)
        return InvitationEntry(date: date, practice: practice, canChange: onHomeScreen && catalog.practices.count > 1)
    }

    func placeholder(in context: Context) -> InvitationEntry {
        InvitationEntry(date: Date(), practice: PracticeCatalog.fallback.suggested(at: Date()))
    }

    func getSnapshot(in context: Context, completion: @escaping (InvitationEntry) -> Void) {
        let date = Date()
        let catalog = loadCatalog()
        completion(entry(at: date, in: catalog, choice: onHomeScreen ? HomeWidgetChoice.read() : nil))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<InvitationEntry>) -> Void) {
        let date = Date()
        let catalog = loadCatalog()
        let choice = onHomeScreen ? HomeWidgetChoice.read() : nil
        let entries = PracticeSchedule.moments(from: date, days: 3, catalog: catalog).map { moment in
            entry(at: moment.date, in: catalog, choice: choice, scheduled: catalog.practice(id: moment.practiceID))
        }
        let usableEntries = entries.isEmpty ? [entry(at: date, in: catalog, choice: choice)] : entries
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
                .widgetURL(context.state.destination)
                .activitySystemActionForegroundColor(.primary)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "circle.dotted")
                        .font(.title3)
                        .foregroundStyle(Color(hex: 0xC8E5EF))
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
                Image(systemName: "circle.dotted")
                    .foregroundStyle(Color(hex: 0xC8E5EF))
                    .accessibilityLabel("此刻正念陪伴")
            } compactTrailing: {
                Text(context.state.practiceID.isEmpty ? "正念" : "此刻")
                    .font(.caption2)
                    .foregroundStyle(.white)
            } minimal: {
                Image(systemName: "circle.dotted")
                    .foregroundStyle(Color(hex: 0xC8E5EF))
                    .accessibilityLabel("此刻正念陪伴")
            }
            .widgetURL(context.state.destination)
            .keylineTint(.white.opacity(0.65))
        }
    }
}

struct CompanionLockScreenView: View {
    let context: ActivityViewContext<MindfulnessAttributes>

    var body: some View {
        if context.state.practiceID.isEmpty {
            HStack(spacing: 14) {
                Image(systemName: "circle.dotted")
                    .font(.system(size: 26, weight: .regular))
                    .foregroundStyle(.primary)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text("回到正念").font(.headline)
                    if context.isStale {
                        Text("轻点打开此刻正念").font(.caption).foregroundStyle(.secondary)
                    } else {
                        HStack(spacing: 3) {
                            Text("此刻正念 · 陪伴至")
                            Text(context.attributes.endsAt, style: .time)
                        }.font(.caption).foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 2)
                Image(systemName: "chevron.right").font(.footnote.weight(.medium))
                    .foregroundStyle(.secondary).accessibilityHidden(true)
            }
            .padding(.vertical, 14).padding(.horizontal, 20)
            .activityBackgroundTint(nil)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("回到正念，轻点打开此刻正念")
        } else {
            invitation
        }
    }

    private var invitation: some View {
        HStack(alignment: .center, spacing: 14) {
            Image(systemName: "circle.dotted")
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
