import SwiftUI

struct PracticeView: View {
    @Bindable var model: AppModel
    let practice: Practice
    @State private var session: PracticeSession
    @State private var detail: PracticeDetail?
    @State private var isLeaving = false
    @State private var fieldReaction = 0
    @State private var breathFeedback = BreathHapticFeedback()
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(model: AppModel, practice: Practice) {
        self.model = model
        self.practice = practice
        _session = State(initialValue: PracticeSession(practice: practice))
    }
    private var palette: PaperPalette { PaperPalette(scheme) }
    private var isFavorite: Bool { model.preferences.favoriteIDs.contains(practice.id) }
    private var artworkMoves: Bool {
        model.preferences.motionEnabled && session.motionAllowedByUser && detail == nil && !isLeaving
            && model.routeMessage == nil
    }
    private var artworkIsPresent: Bool { !typeSize.isAccessibilitySize || !session.textVisible }
    private var breathFeedbackAllowed: Bool {
        practice.family == .breath && model.preferences.breathingHapticsEnabled
            && artworkMoves && artworkIsPresent && scenePhase == .active && !reduceMotion
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        if session.textVisible {
                            InvitationText(anchor: practice.anchorText, support: practice.supportText,
                                           anchorID: "session.anchor", supportID: "session.support")
                                .transition(.opacity.animation(reduceMotion ? nil : InteractionMotion.reading))
                                .accessibilitySortPriority(2)
                        } else {
                            Button {
                                setTextVisible(true)
                            } label: { Label("显示文字", systemImage: "text.alignleft").frame(minHeight: 44) }
                                .buttonStyle(FastPressStyle())
                                .transition(.opacity)
                                .accessibilityIdentifier("session.showText")
                        }
                        Spacer(minLength: typeSize.isAccessibilitySize ? 16 : 180)
                    }
                    .padding(.horizontal, 28)
                    .padding(.top, typeSize.isAccessibilitySize ? 24 : 42)
                    .padding(.bottom, 28)
                    .frame(maxWidth: 620, alignment: .leading)
                    .frame(minHeight: geometry.size.height, alignment: .topLeading)
                    .frame(maxWidth: .infinity)
                }
            }
            .foregroundStyle(palette.ink)
            .safeAreaInset(edge: .bottom, spacing: 0) { bottomActions }
            .background {
                ZStack {
                    palette.ground
                    if artworkIsPresent {
                        PresenceField(family: practice.family, presentation: .immersion,
                                      animated: artworkMoves, reaction: fieldReaction,
                                      onBreathPhase: handleBreathPhase)
                            .overlay(alignment: .top) {
                                LinearGradient(stops: [
                                    .init(color: palette.ground.opacity(0.98), location: 0),
                                    .init(color: palette.ground.opacity(0.90), location: 0.27),
                                    .init(color: palette.ground.opacity(0), location: 0.54)
                                ], startPoint: .top, endPoint: .bottom)
                                .opacity(session.textVisible ? 1 : 0)
                            }
                    }
                }
            }
            .navigationTitle(practice.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(palette.ground.opacity(0.94), for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: close) { Image(systemName: "xmark").frame(minWidth: 44, minHeight: 44) }
                        .buttonStyle(FastPressStyle(pressedScale: 0.9))
                        .accessibilityLabel("关闭练习").accessibilityIdentifier("session.close")
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        withAnimation(reduceMotion ? nil : .spring(duration: 0.24, bounce: 0.12)) {
                            model.toggleFavorite(practice.id)
                        }
                    } label: {
                        Image(systemName: isFavorite ? "bookmark.fill" : "bookmark")
                            .contentTransition(reduceMotion ? .identity : .symbolEffect(.replace, options: .nonRepeating.speed(1.8)))
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .buttonStyle(FastPressStyle(pressedScale: 0.9))
                    .accessibilityLabel(isFavorite ? "取消收藏" : "收藏练习")
                    .accessibilityValue(isFavorite ? "已收藏" : "未收藏")
                    .accessibilityIdentifier("session.favorite")
                    moreMenu
                }
            }
            .sheet(item: $detail) { destination in
                NavigationStack {
                    Group {
                        switch destination {
                        case .guidance: PracticeGuidanceView(practice: practice, catalog: model.catalog)
                        case .sources: PracticeSourcesView(practice: practice, catalog: model.catalog)
                        }
                    }
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button { detail = nil } label: { Text("关闭").frame(minHeight: 44) }
                                .buttonStyle(FastPressStyle())
                                .accessibilityIdentifier("session.detail.close")
                        }
                    }
                }
                .tint(Color("AccentColor"))
                .preferredColorScheme(model.colorScheme)
                .presentationDragIndicator(.visible)
                .routeErrorAlert(model: model)
            }
            .onAppear { session.didPresent(model: model) }
            .onChange(of: model.presentation.practiceLinkRevision) { _, _ in
                detail = nil
            }
            .onChange(of: breathFeedbackAllowed) { _, allowed in
                if !allowed { breathFeedback.stop() }
            }
            .onDisappear { breathFeedback.stop() }
        }
        .tint(Color("AccentColor"))
        .routeErrorAlert(model: model, isPresentedHere: detail == nil)
    }

    private var bottomActions: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 16) {
                guidanceButton.fixedSize(horizontal: true, vertical: false)
                Spacer(minLength: 16)
                exitButton.fixedSize(horizontal: true, vertical: false)
            }
            VStack(spacing: 4) {
                guidanceButton
                exitButton
            }
        }
        .buttonStyle(FastPressStyle())
        .padding(.horizontal, 28)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background {
            if typeSize.isAccessibilitySize {
                // Reading can scroll beneath this fixed region. Keep the
                // actual actions opaque; the outer gradient fades above them.
                palette.ground.ignoresSafeArea(edges: .bottom)
            }
        }
        .background {
            LinearGradient(colors: [palette.ground.opacity(0), palette.ground.opacity(0.97), palette.ground],
                           startPoint: .top, endPoint: .bottom)
                .padding(.top, -20).ignoresSafeArea(edges: .bottom)
        }
    }

    private var guidanceButton: some View {
        Button {
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.32, extraBounce: 0)) { detail = .guidance }
        } label: {
            Text("多一点引导")
                .font(.subheadline)
                .foregroundStyle(palette.secondary)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .accessibilityIdentifier("session.guidance")
    }

    private var exitButton: some View {
        Button(action: close) {
            Text("到这里就好")
                .font(.body.weight(.medium))
                .foregroundStyle(palette.accent)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .accessibilityIdentifier("session.end")
    }

    private var moreMenu: some View {
        Menu {
            Button {
                setTextVisible(!session.textVisible)
            } label: {
                Label(session.textVisible ? "收起文字" : "显示文字", systemImage: session.textVisible ? "text.badge.minus" : "text.alignleft")
            }.accessibilityIdentifier("session.toggleText")
            if reduceMotion {
                Button("系统已开启减少动态效果") { }
                    .disabled(true)
                    .accessibilityIdentifier("session.motionUnavailable")
            } else if !model.preferences.motionEnabled {
                Button("光影流动已在设置中关闭") { }
                    .disabled(true)
                    .accessibilityIdentifier("session.motionUnavailable")
            } else if !artworkIsPresent {
                Button(practice.family == .breath ? "大字阅读时暂停光影与触感" : "收起文字后可观看光影") { }
                    .disabled(true)
                    .accessibilityIdentifier("session.motionUnavailable")
            } else {
                Button { session.motionAllowedByUser.toggle() } label: {
                    Label(session.motionAllowedByUser ? "让画面停一会儿" : "让画面继续", systemImage: session.motionAllowedByUser ? "pause" : "sparkles")
                }.accessibilityIdentifier("session.toggleMotion")
            }
            if practice.family == .breath {
                Toggle("呼吸节奏触感", isOn: $model.preferences.breathingHapticsEnabled)
                    .accessibilityIdentifier("session.breathingHaptics")
            }
            Button { detail = .sources } label: {
                Label("练习说明与出处", systemImage: "book")
            }.accessibilityIdentifier("session.sourcesButton")
        } label: {
            Image(systemName: "ellipsis").frame(minWidth: 44, minHeight: 44)
        }
        .buttonStyle(FastPressStyle(pressedScale: 0.9))
        .accessibilityLabel("更多选项")
        .accessibilityIdentifier("session.more")
    }

    private func close() {
        guard !isLeaving else { return }
        breathFeedback.stop()
        isLeaving = true
        session.dismiss()
        dismiss()
    }

    private func setTextVisible(_ visible: Bool) {
        guard session.textVisible != visible else { return }
        withAnimation(reduceMotion ? nil : InteractionMotion.reading) {
            session.textVisible = visible
        }
        // One spatial response belongs to withdrawing/restoring the reading
        // layer. The field itself gates it under Reduce Motion and motion-off.
        fieldReaction += 1
    }

    private func handleBreathPhase(_ opening: Bool) {
        guard breathFeedbackAllowed else { breathFeedback.stop(); return }
        breathFeedback.play(opening: opening)
    }
}

private enum PracticeDetail: String, Identifiable {
    case guidance, sources
    var id: String { rawValue }
}

struct PracticeGuidanceView: View {
    let practice: Practice
    let catalog: PracticeCatalog
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Text("选一句用得上的，就可以停在这里。")
                    .font(.subheadline).foregroundStyle(PaperPalette(scheme).secondary)
                VStack(alignment: .leading, spacing: 24) {
                    ForEach(Array(practice.steps.enumerated()), id: \.offset) { _, step in
                        Text(step.text).font(.body).lineSpacing(7)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Button("收起引导") { dismiss() }
                    .buttonStyle(FastPressStyle(surface: .tinted))
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("session.guidance.return")
                Divider()
                NavigationLink { PracticeSourcesView(practice: practice, catalog: catalog) } label: {
                    Label("练习说明与出处", systemImage: "book").frame(minHeight: 44)
                }
            }
            .padding(28).frame(maxWidth: 620, alignment: .leading).frame(maxWidth: .infinity)
        }
        .background(PaperPalette(scheme).ground).foregroundStyle(PaperPalette(scheme).ink)
        .navigationTitle("可以这样试试").navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("session.guidance.content")
    }
}
