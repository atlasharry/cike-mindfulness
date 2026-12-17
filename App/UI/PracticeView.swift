import SwiftUI
import UIKit

struct PracticeView: View {
    @Bindable var model: AppModel
    let practice: Practice
    @State private var clock: PracticeTime
    @State private var choosingTime = false
    @State private var paused = false
    @State private var previousIdle: Bool?
    @State private var suspendedSound: Ambience?
    @State private var session: PracticeSession
    @State private var guidance: Guidance
    @State private var voice = SpokenGuide()
    @State private var detail: PracticeDetail?
    @State private var isLeaving = false
    @State private var fieldReaction = 0
    @State private var breathFeedback = BreathHapticFeedback()
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(model: AppModel, practice: Practice) {
        self.model = model
        self.practice = practice
        _clock = State(initialValue: PracticeTime(model.preferences.practiceLength))
        _session = State(initialValue: PracticeSession(practice: practice))
        _guidance = State(initialValue: Guidance(practice: practice))
    }

    private var palette: PaperPalette { PaperPalette(scheme, tone) }
    private var isFavorite: Bool { model.preferences.favoriteIDs.contains(practice.id) }
    private var motion: Bool { model.preferences.motionEnabled && !reduceMotion && session.motionAllowedByUser }
    private var active: Bool {
        scenePhase == .active && detail == nil && !isLeaving && model.routeMessage == nil
            && model.presentation.current == .practice(practice.id)
    }
    private var acceptsTouch: Bool { active && !model.soundscape.isChoosing && !choosingTime && !clock.finished && voice.errorMessage == nil }
    private var artworkMoves: Bool { motion && !paused && acceptsTouch && artworkIsPresent }
    private var artworkIsPresent: Bool { !typeSize.isAccessibilitySize || !session.textVisible }
    private var breathFeedbackAllowed: Bool {
        practice.family == .breath && model.preferences.breathingHapticsEnabled && artworkMoves
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(practice.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar(.hidden, for: .navigationBar)
                .toolbarBackground(.hidden, for: .navigationBar)
                .sheet(item: $detail) { destination in
                    NavigationStack {
                        Group {
                            switch destination {
                            case .guidance:
                                PracticeGuidanceView(practice: practice, catalog: model.catalog,
                                                     selected: guidance.index) { index in
                                    show(index)
                                    detail = nil
                                }
                            case .sources: PracticeSourcesView(practice: practice, catalog: model.catalog)
                            case .companion: CompanionView(model: model, offeredPractice: practice)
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
                    .tint(palette.accent)
                    .preferredColorScheme(model.colorScheme)
                    .presentationDragIndicator(.visible)
                    .routeErrorAlert(model: model)
                }
                .alert("暂时无法朗读", isPresented: Binding(
                    get: { voice.errorMessage != nil },
                    set: { if !$0 { voice.errorMessage = nil } }
                )) {
                    Button("好", role: .cancel) {}
                } message: {
                    Text(voice.errorMessage ?? "")
                }
        }
        .tint(palette.accent)
        .onAppear {
            if previousIdle == nil { previousIdle = UIApplication.shared.isIdleTimerDisabled }
            session.didPresent(model: model)
            updateTime()
        }
        .onChange(of: acceptsTouch) { _, _ in updateTime() }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { suspendedSound = nil }
        }
        .task(id: clock) { await finishWhenDue() }
        .onChange(of: model.presentation.practiceLinkRevision) { _, _ in
            detail = nil
            model.soundscape.isChoosing = false
        }
        .onChange(of: breathFeedbackAllowed) { _, allowed in if !allowed { breathFeedback.stop() } }
        .onChange(of: active) { _, active in if !active { voice.stop() } }
        .onChange(of: model.preferences.guideVoice) { _, choice in
            if voice.isPlaying && active && !clock.finished { voice.read(guidance, voice: choice) }
        }
        .onChange(of: voice.advanceRequest) { _, _ in
            guard voice.isWaiting, active, !guidance.isLast else { return }
            show(guidance.index + 1, userInitiated: false)
        }
        .onChange(of: model.soundscape.interruption) { _, _ in suspendedSound = nil; voice.stop() }
        .onDisappear {
            model.journal.finish(session.sessionID)
            clock.setRunning(false, at: now)
            if let previousIdle { UIApplication.shared.isIdleTimerDisabled = previousIdle }
            voice.stop()
            breathFeedback.stop()
            model.soundscape.stop()
        }
        .routeErrorAlert(model: model, isPresentedHere: detail == nil && !model.soundscape.isChoosing)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Button(action: close) {
                Image(systemName: "xmark").font(.system(size: 18, weight: .light))
                    .frame(width: 46, height: 46).contentShape(Rectangle())
            }
            .buttonStyle(FastPressStyle())
            .accessibilityLabel("关闭练习").accessibilityIdentifier("session.close")
            Spacer(minLength: 0)
            if clock.finished {
                Text(practice.title).font(.reading(18, relativeTo: .body)).tracking(1)
                    .accessibilityAddTraits(.isHeader)
            } else {
                LengthMenu(model: model, inPractice: true, restart: changeLength) { presented in
                    choosingTime = presented
                }
                .foregroundStyle(palette.secondary)
            }
            Spacer(minLength: 0)
            moreMenu
        }
        .padding(.horizontal, 16).padding(.top, 4)
    }

    private var content: some View {
        VStack(spacing: 0) {
            header
            GeometryReader { geometry in
                ScrollViewReader { reader in
                    ScrollView {
                        reading(in: geometry.size).id("reading")
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .scrollIndicators(.hidden)
                    .onChange(of: guidance.index) { _, _ in
                        if typeSize.isAccessibilitySize { reader.scrollTo("reading", anchor: .top) }
                    }
                    .onChange(of: session.textVisible) { _, _ in reader.scrollTo("reading", anchor: .top) }
                    .onChange(of: clock.finished) { _, _ in reader.scrollTo("reading", anchor: .top) }
                }
            }
            bottomActions
        }
        .foregroundStyle(palette.ink)
        .background(palette.ground.ignoresSafeArea())
    }

    private func reading(in size: CGSize) -> some View {
        let wide = size.width >= 570 && size.height < 460 && !typeSize.isAccessibilitySize && session.textVisible
        let layout = wide ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
        let showText = session.textVisible || clock.finished
        let width = wide ? min(332, size.width * 0.43) : min(size.width, 560)
        let reserve = (clock.isTimed ? 72.0 : 0) + (showText ? 228 : 0)
        let diameter = wide ? max(124, min(width, size.height - 78)) :
            max(154, min(width * 0.94, size.height - reserve, size.height * (showText ? 0.56 : 0.76)))
        return VStack(spacing: 0) {
            Spacer(minLength: 4)
            layout {
                VStack(spacing: 0) {
                    if artworkIsPresent {
                        PresenceField(scene: .init(practice.family), animated: artworkMoves,
                                      interactive: acceptsTouch && !paused,
                                      haptics: model.preferences.surfaceFeedback, practice: true,
                                      reaction: fieldReaction, onBreathPhase: handleBreathPhase,
                                      handTakesPriority: {
                                          if breathFeedbackAllowed { breathFeedback.yieldToTouch() }
                                      }, label: "轻触画面，\(practice.family.invitation)")
                            .frame(width: diameter, height: diameter)
                            .accessibilityIdentifier("session.touch")
                            .scaleEffect(clock.finished && motion ? 0.84 : 1)
                            .opacity(clock.finished ? 0.62 : 1)
                            .animation(motion ? .easeInOut(duration: 1.3) : nil, value: clock.finished)
                    }
                    if clock.isTimed {
                        PassingTime(time: clock, picture: model.preferences.timePicture, animated: motion)
                            .frame(height: wide ? 52 : 70)
                            .padding(.horizontal, wide ? 20 : 42)
                            .padding(.top, artworkIsPresent ? -8 : 12)
                    }
                }.frame(width: wide ? width : nil)
                if !wide { Spacer(minLength: showText ? 12 : 0) }
                if showText || voice.isPlaying {
                    VStack(spacing: 8) {
                        if clock.finished {
                            BalancedText(practice.closing)
                                .font(.reading(22, relativeTo: .title2)).lineSpacing(8)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 32)
                                .accessibilityIdentifier("session.closing")
                        } else {
                            if session.textVisible {
                                CueReader(guidance: guidance, motion: motion, select: { show($0) })
                                    .accessibilitySortPriority(2)
                                    .transition(.opacity)
                            }
                            GuideTransport(guidance: guidance, playing: voice.isPlaying,
                                           motion: motion, select: { show($0) }, toggleVoice: toggleVoice)
                                .padding(.horizontal, 26).frame(maxWidth: 390)
                        }
                    }
                    .frame(maxWidth: 530)
                    .transition(.opacity)
                }
            }
            Spacer(minLength: wide ? 5 : 20)
        }
        .frame(minHeight: size.height).frame(maxWidth: .infinity)
    }

    private var bottomActions: some View {
        Group {
            if clock.finished {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 28) {
                        repeatButton.fixedSize()
                        leaveButton.fixedSize()
                    }
                    VStack(spacing: 6) { repeatButton; leaveButton }
                }
                .transition(.opacity)
            } else {
                HStack(spacing: 30) {
                    SoundscapeButton(model: model).disabled(paused)
                    if clock.isTimed {
                        Button { togglePause() } label: {
                            Image(systemName: paused ? "play.fill" : "pause.fill")
                                .font(.system(size: 18, weight: .medium))
                                .frame(width: 58, height: 58)
                                .foregroundStyle(palette.onAccent).background(palette.accent, in: Circle())
                                .contentTransition(motion ? .symbolEffect(.replace) : .identity)
                        }
                        .buttonStyle(FastPressStyle(pressedScale: 0.92))
                        .accessibilityLabel(paused ? "继续练习" : "暂停练习")
                        .accessibilityIdentifier("session.pause")
                    }
                    RoundAction(symbol: session.textVisible ? "eye.slash" : "text.alignleft",
                                title: session.textVisible ? "收起文字" : "显示文字",
                                filled: !session.textVisible) { setTextVisible(!session.textVisible) }
                        .accessibilityIdentifier(session.textVisible ? "session.hideText" : "session.showText")
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: 60)
        .padding(.horizontal, 18).padding(.vertical, 14)
        .background(palette.ground)
    }

    private var repeatButton: some View {
        Button("再来一次") { startAgain() }.buttonStyle(FastPressStyle())
            .foregroundStyle(palette.secondary).frame(minHeight: 46).accessibilityIdentifier("session.again")
    }

    private var leaveButton: some View {
        PrimaryButton(title: typeSize.isAccessibilitySize ? "结束" : "到这里就好", action: close)
            .accessibilityIdentifier("session.end")
    }

    private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    private func updateTime() {
        let mayRun = acceptsTouch && !paused && !clock.finished
        let stamp = now
        clock.setRunning(mayRun, at: stamp)
        if mayRun && model.preferences.recordTime {
            model.journal.begin(id: session.sessionID, practiceID: practice.id, occasion: model.occasion(for: practice.id),
                                limit: clock.remaining(at: stamp), uptime: stamp)
        } else {
            model.journal.finish(session.sessionID, uptime: stamp)
        }
        guard let previousIdle else { return }
        UIApplication.shared.isIdleTimerDisabled = (mayRun && clock.isTimed) || previousIdle
    }

    private func finishWhenDue() async {
        guard clock.running, clock.isTimed else { return }
        while let left = clock.remaining(at: now), left > 0 {
            do { try await Task.sleep(for: .seconds(max(0.01, left))) } catch { return }
        }
        guard !Task.isCancelled, clock.running, acceptsTouch, !paused else { return }
        var done = clock
        guard done.settleIfDue(at: now) else { return }
        voice.finishSentence()
        model.soundscape.stop()
        breathFeedback.stop()
        model.feedback(.close)
        withAnimation(motion ? .easeInOut(duration: 0.85) : nil) {
            session.textVisible = true
            clock = done
        }
        updateTime()
        if UIAccessibility.isVoiceOverRunning {
            UIAccessibility.post(notification: .announcement, argument: practice.closing)
        }
    }

    private func togglePause() {
        guard !clock.finished else { return }
        model.feedback(.selection)
        paused.toggle()
        if paused {
            voice.stop()
            breathFeedback.stop()
            suspendedSound = model.soundscape.selection
            model.soundscape.stop()
        } else if let suspendedSound {
            model.soundscape.choose(suspendedSound)
            self.suspendedSound = nil
        }
        updateTime()
    }

    private func changeLength(_ length: PracticeLength) {
        clock = PracticeTime(length)
        if length == .free && paused { togglePause() }
        updateTime()
    }

    private func startAgain() {
        voice.stop()
        model.feedback(.open)
        guidance.restart()
        clock = PracticeTime(model.preferences.practiceLength)
        paused = false
        fieldReaction += 1
        updateTime()
    }

    private func toggleVoice() {
        model.feedback(.selection)
        guard !voice.isPlaying else { voice.stop(); return }
        if paused { togglePause() }
        voice.read(guidance, voice: model.preferences.guideVoice)
    }

    private func show(_ index: Int, userInitiated: Bool = true) {
        guard guidance.cues.indices.contains(index) else { return }
        if userInitiated { model.feedback(.selection) }
        withAnimation(motion ? InteractionMotion.reading : nil) {
            guidance.go(to: index)
            if userInitiated { session.textVisible = true }
        }
        fieldReaction += 1
        if voice.isPlaying { voice.read(guidance, voice: model.preferences.guideVoice) }
    }

    private var moreMenu: some View {
        Menu {
            if !clock.finished {
                Button { detail = .guidance } label: {
                    Label("全部引导", systemImage: "text.justify.left")
                }.accessibilityIdentifier("session.guidance")
            }
            Button { model.toggleFavorite(practice.id) } label: {
                Label(isFavorite ? "取消收藏" : "收藏练习", systemImage: isFavorite ? "bookmark.fill" : "bookmark")
            }.accessibilityIdentifier("session.favorite")
                .accessibilityValue(isFavorite ? "已收藏" : "未收藏")

            Button { detail = .companion } label: {
                Label("锁屏上的入口", systemImage: "lock.rectangle")
            }.accessibilityIdentifier("session.companion")
            if !clock.finished {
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
                    Button { session.motionAllowedByUser.toggle(); model.feedback(.selection) } label: {
                        Label(session.motionAllowedByUser ? "让画面停一会儿" : "让画面继续", systemImage: session.motionAllowedByUser ? "pause" : "sparkles")
                    }.accessibilityIdentifier("session.toggleMotion")
                }
                Picker("引导声音", selection: $model.preferences.guideVoice) {
                    ForEach(GuideVoice.allCases, id: \.self) { style in Text(style.title).tag(style) }
                }
                .pickerStyle(.menu)
                .accessibilityIdentifier("session.guideVoice")
                Picker("朗读间隔", selection: $voice.spacing) {
                    ForEach(SpokenGuide.Spacing.allCases, id: \.self) { spacing in
                        Text(spacing.title).tag(spacing)
                    }
                }
                .pickerStyle(.menu)
                .accessibilityIdentifier("session.spacing")
                Toggle("轻触反馈", isOn: $model.preferences.hapticsEnabled)
                    .accessibilityIdentifier("session.haptics")
                if practice.family == .breath {
                    Toggle("呼吸节奏触感", isOn: $model.preferences.breathingHapticsEnabled)
                        .accessibilityIdentifier("session.breathingHaptics")
                }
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
        model.feedback(.close)
        voice.stop()
        breathFeedback.stop()
        isLeaving = true
        if let previousIdle { UIApplication.shared.isIdleTimerDisabled = previousIdle }
        clock.setRunning(false, at: now)
        model.journal.finish(session.sessionID)
        session.dismiss()
        dismiss()
    }

    private func setTextVisible(_ visible: Bool) {
        guard session.textVisible != visible else { return }
        model.feedback(.selection)
        withAnimation(motion ? InteractionMotion.reading : nil) {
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
    case guidance, sources, companion
    var id: String { rawValue }
}

struct PracticeGuidanceView: View {
    let practice: Practice
    let catalog: PracticeCatalog
    let selected: Int
    let choose: (Int) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Text("轻点一句回到练习。也可以在练习时左右轻扫文字来换句。")
                    .font(.subheadline).foregroundStyle(PaperPalette(scheme, tone).secondary)
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(Array(Guidance(practice: practice).cues.enumerated()), id: \.offset) { index, cue in
                        Button { choose(index) } label: {
                            HStack(spacing: 12) {
                                Image(systemName: index == selected ? "circle.inset.filled" : "circle")
                                    .font(.caption).foregroundStyle(PaperPalette(scheme, tone).accent)
                                VStack(alignment: .leading, spacing: 7) {
                                    Text(cue.text).font(.body).lineSpacing(6)
                                    if !cue.support.isEmpty {
                                        Text(cue.support).font(.callout).lineSpacing(4)
                                            .foregroundStyle(PaperPalette(scheme, tone).secondary)
                                    }
                                }
                                .fixedSize(horizontal: false, vertical: true)
                                .multilineTextAlignment(.leading)
                                Spacer(minLength: 0)
                            }
                            .frame(minHeight: 44)
                            .padding(10)
                            .background(PaperPalette(scheme, tone).accent.opacity(index == selected ? 0.10 : 0),
                                        in: RoundedRectangle(cornerRadius: 16))
                        }
                        .buttonStyle(FastPressStyle(pressedScale: 0.985))
                        .accessibilityIdentifier("session.cue.\(index)")
                        .accessibilityAddTraits(index == selected ? .isSelected : [])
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
        .background(PaperPalette(scheme, tone).ground).foregroundStyle(PaperPalette(scheme, tone).ink)
        .navigationTitle("可以这样试试").navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("session.guidance.content")
    }
}
