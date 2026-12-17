import SwiftUI
import UIKit

struct SitSetup: View {
    @Bindable var model: AppModel
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.accessibilityReduceMotion) private var reduce
    private var motion: Bool { !reduce && model.preferences.motionEnabled }
    private var paper: PaperPalette { PaperPalette(scheme, tone) }

    private var invitation: String {
        switch model.sitSound {
        case .rain: "听一滴雨落下，等下一滴。"
        case .shore: "听浪声靠近，再听它退去。"
        case .forest: "听见鸟鸣，也听听两声之间的安静。"
        case nil: "找个舒服的姿势，听听身边的声音。"
        }
    }

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(spacing: 0) {
                    Text("静坐")
                        .font(.reading(26, relativeTo: .title2)).tracking(2.5)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 28).padding(.top, 18)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 10)
                    StillScene(sound: model.sitSound,
                               animated: motion && model.selectedTab == 3 && model.presentation.current == nil && model.routeMessage == nil,
                               interactive: model.selectedTab == 3 && model.presentation.current == nil && model.routeMessage == nil,
                               haptics: model.preferences.surfaceFeedback)
                        .frame(height: type.isAccessibilitySize ? 140 : max(182, min(365, geo.size.height * 0.43)))
                        .id(model.sitSound).transition(.opacity)
                    VStack(spacing: 12) {
                        Text(model.sitSound?.title ?? "安静坐一会儿")
                            .font(.reading(27)).tracking(1.5)
                            .accessibilityIdentifier("sit.title")
                        BalancedText(invitation).font(.body).lineSpacing(5).foregroundStyle(paper.secondary)
                    }
                    .multilineTextAlignment(.center).padding(.horizontal, 24)
                    .id(model.sitSound).transition(motion ? InteractionMotion.replacingText : .identity)
                    Spacer(minLength: 24)
                    VStack(spacing: 22) {
                        SoundChoices(selected: model.sitSound, prefix: "sit.sound") { sound in
                            guard model.sitSound != sound else { return }
                            model.feedback(.selection)
                            model.sitSound = sound
                        }
                        let start = Button { model.beginSit() } label: {
                            Text("开始静坐").tracking(1).font(.body.weight(.medium))
                                .frame(minWidth: 100, minHeight: 54).contentShape(Rectangle())
                        }.buttonStyle(FastPressStyle()).accessibilityIdentifier("sit.start")
                        let duration = LengthMenu(model: model, identifier: "sit.duration")
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 14) {
                                start
                                Rectangle().fill(paper.onAccent.opacity(0.27)).frame(width: 1, height: 18)
                                duration
                            }
                            .fixedSize().foregroundStyle(paper.onAccent)
                            .padding(.leading, 12).padding(.trailing, 20).background(paper.accent, in: Capsule())
                            VStack(spacing: 6) {
                                start.padding(.horizontal, 22).background(paper.accent, in: Capsule())
                                    .foregroundStyle(paper.onAccent)
                                duration
                            }
                        }
                        if model.preferences.practiceLength != .free {
                            Button {
                                model.sitBell.toggle()
                                model.feedback(.selection)
                            } label: {
                                Label(model.sitBell ? "到时响一声磬" : "到时无声",
                                      systemImage: model.sitBell ? "bell" : "bell.slash")
                                    .font(.subheadline)
                                    .frame(minHeight: 44).contentShape(Rectangle())
                            }
                            .buttonStyle(FastPressStyle()).foregroundStyle(paper.secondary)
                            .accessibilityLabel("到时响一声磬")
                            .accessibilityValue(model.sitBell ? "已开启" : "已关闭")
                            .accessibilityAddTraits(model.sitBell ? .isSelected : [])
                            .accessibilityIdentifier("sit.bell")
                        }
                    }
                    .frame(maxWidth: 450).padding(.horizontal, 26)
                    Spacer(minLength: 12)
                }
                .frame(minHeight: geo.size.height)
                .animation(motion ? .easeInOut(duration: 0.65) : nil, value: model.sitSound)
                .animation(motion ? InteractionMotion.list : nil, value: model.preferences.practiceLength)
            }
            .scrollBounceBehavior(.basedOnSize).scrollIndicators(.hidden)
            .accessibilityHidden(model.presentation.current == .sit)
        }
        .background(paper.ground.ignoresSafeArea())
        .tint(paper.accent).foregroundStyle(paper.ink)
        .toolbar(.hidden, for: .navigationBar)
    }
}

struct SittingView: View {
    @Bindable var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    @Environment(\.scenePhase) private var scene
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.dynamicTypeSize) private var type
    @State private var session: QuietSession
    @State private var visitID = UUID()
    @State private var hidden = false
    @State private var previousIdle = false
    @State private var exiting = false
    @State private var currentSound: Ambience?

    init(model: AppModel) {
        self.model = model
        _session = State(initialValue: QuietSession(length: model.preferences.practiceLength))
        _currentSound = State(initialValue: model.sitSound)
    }

    private var running: Bool { session.phase == .sitting }
    private var rested: Bool { session.phase == .rested }
    private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }
    private var paper: PaperPalette { PaperPalette(scheme, tone) }
    private var motion: Bool { model.preferences.motionEnabled && !reduce }
    private var status: String {
        if rested { return "慢慢回到这里" }
        if !running { return "已暂停" }
        if model.soundscape.failed { return "声音暂不可用" }
        if model.soundscape.loading { return "正在准备声音…" }
        return currentSound?.title ?? "静坐"
    }

    var body: some View {
        GeometryReader { geometry in
            let compact = geometry.size.height < 500
            VStack(spacing: 0) {
                HStack {
                    RoundAction(symbol: "xmark", title: "结束静坐", action: close)
                        .accessibilityIdentifier("sit.exit")
                    Spacer()
                    if !rested && !hidden { soundMenu.transition(.opacity) }
                    if running {
                        RoundAction(symbol: hidden ? "eye" : "eye.slash",
                                    title: hidden ? "显示操作" : "收起操作", filled: hidden) { changeFocus() }
                            .accessibilityHint("也可以轻点画面切换")
                            .accessibilityIdentifier("sit.focus")
                    }
                }
                .padding(.horizontal, 17).padding(.top, 4)
                .background(paper.ground.ignoresSafeArea(edges: .top))
                GeometryReader { viewport in
                    scenery(in: viewport.size, compact: compact)
                }
                if !hidden {
                    HStack(spacing: 24) {
                        if !rested {
                            RoundAction(symbol: running ? "pause.fill" : "play.fill",
                                        title: running ? "暂停" : "继续") {
                                model.feedback(.selection)
                                if running { pause() } else { resume() }
                            }.accessibilityIdentifier("sit.pause")
                        }
                        PrimaryButton(title: type.isAccessibilitySize ? "结束" : "到这里就好", action: close)
                            .accessibilityLabel("到这里就好")
                            .accessibilityIdentifier("sit.end")
                    }
                    .padding(.horizontal, 20).padding(.vertical, compact ? 6 : 18)
                    .transition(.opacity)
                }
            }
            .background(paper.ground.ignoresSafeArea())
        }
        .foregroundStyle(paper.ink).tint(paper.accent)
        .onAppear {
            guard session.phase == .ready else { return }
            previousIdle = UIApplication.shared.isIdleTimerDisabled
            model.haptic()
            resume()
        }
        .onChange(of: scene) { _, phase in if phase != .active { pause() } }
        .onChange(of: model.soundscape.interruption) { _, _ in pause() }
        .onChange(of: model.routeMessage) { _, error in if error != nil { pause() } }
        .onChange(of: model.presentation.current) { _, route in if route != .sit { pause() } }
        .onDisappear {
            model.journal.finish(visitID)
            UIApplication.shared.isIdleTimerDisabled = previousIdle
            model.soundscape.stop()
        }
        .task(id: session.phase) {
            // Sleep and system uptime use different clocks. If a wakeup is
            // early, wait out the remainder instead of leaving the timer at zero.
            guard running, session.duration != nil else { return }
            while running, let delay = session.remaining(at: now), delay > 0 {
                do { try await Task.sleep(for: .seconds(max(0.01, delay))) } catch { return }
            }
            guard !Task.isCancelled, scene == .active, !exiting, model.presentation.current == .sit,
                  session.finishIfDue(at: now) else { return }
            model.journal.finish(visitID)
            UIApplication.shared.isIdleTimerDisabled = previousIdle
            hidden = false
            model.feedback(.returnTouch)
            if model.sitBell { model.soundscape.ring() } else { model.soundscape.stop() }
        }
        .routeErrorAlert(model: model)
    }

    private func scenery(in size: CGSize, compact: Bool) -> some View {
        let hasLevel = !rested && currentSound != nil
        let timed = !rested && session.duration != nil
        let header = compact ? 66.0 : timed ? 154.0 : 86.0
        let room = size.height - header - (hasLevel ? 50.0 : 0)
        let height = hidden ? size.height : max(compact ? 108 : 160, min(size.width * 1.42, room))
        let layout = compact && !type.isAccessibilitySize
            ? AnyLayout(HStackLayout(spacing: 20)) : AnyLayout(VStackLayout(spacing: 9))
        return ScrollView {
            VStack(spacing: 0) {
                if !hidden {
                    layout {
                        Text(status).font(.reading(26)).multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .contentTransition(.opacity)
                            .accessibilityIdentifier("sit.status")
                        if compact && timed { timeStudy.frame(width: 185) }
                    }
                    .padding(.horizontal, 22).padding(.vertical, compact ? 6 : 20)
                    .frame(maxWidth: .infinity).background(paper.ground)
                    .transition(.opacity)
                }
                StillScene(sound: currentSound, animated: running && motion && !exiting,
                           interactive: running && !exiting, haptics: model.preferences.surfaceFeedback) {
                    changeFocus(fromScene: true)
                }
                .frame(height: height)
                .id(currentSound)
                .transition(.opacity)
                if timed && !compact && !hidden { timeStudy }
                if hasLevel && !hidden {
                    LevelControl(level: Bindable(model.soundscape).volume).padding(.horizontal, 44)
                        .frame(maxWidth: 480).transition(.opacity)
                }
            }
        }
        .scrollBounceBehavior(.basedOnSize).scrollIndicators(.hidden)
    }

    private var soundMenu: some View {
        Menu {
            Picker("自然声", selection: Binding(get: { currentSound }, set: { chooseSound($0) })) {
                Label("安静", systemImage: "speaker.slash")
                    .tag(Ambience?.none).accessibilityIdentifier("sit.mix.silent")
                ForEach(Ambience.allCases) { sound in
                    Label(sound.title, systemImage: sound.symbol).tag(Optional(sound))
                        .accessibilityIdentifier("sit.mix.\(sound.rawValue)")
                }
            }
            .pickerStyle(.inline)
            if model.soundscape.failed, currentSound != nil, running {
                Button("重试播放") { model.soundscape.choose(currentSound) }
            }
        } label: {
            Image(systemName: currentSound?.symbol ?? "speaker.slash")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(paper.ink)
                .frame(width: 46, height: 46)
                .background(paper.accent.opacity(0.075), in: Circle())
        }
        .buttonStyle(FastPressStyle(pressedScale: 0.89))
        .accessibilityLabel("切换自然声")
        .accessibilityValue(currentSound?.title ?? "安静")
        .accessibilityHint(running ? "更换声音和画面，保留本次静坐" : "继续静坐后才会播放")
        .accessibilityIdentifier("sit.soundMenu")
    }

    private func chooseSound(_ next: Ambience?) {
        guard !exiting, !rested, currentSound != next else { return }
        model.feedback(.selection)
        withAnimation(motion ? .easeInOut(duration: 0.55) : nil) {
            currentSound = next
            model.sitSound = next
        }
        model.journal.updateSound(next, id: visitID)
        if running { model.soundscape.choose(next) }
    }

    private var timeStudy: some View {
        PassingTime(time: session.clock, picture: model.preferences.timePicture, animated: motion,
                    identifier: "sit.timePicture")
            .frame(maxWidth: 259).frame(height: 58)
    }

    private func changeFocus(fromScene: Bool = false) {
        guard running, !exiting else { return }
        if !fromScene { model.feedback(.selection) }
        withAnimation(motion ? .easeInOut(duration: 0.45) : nil) {
            hidden.toggle()
        }
    }

    private func resume() {
        guard !exiting, !rested, scene == .active, model.routeMessage == nil,
              model.presentation.current == .sit else { return }
        let stamp = now
        session.start(at: stamp)
        if model.preferences.recordTime {
            model.journal.begin(id: visitID, practiceID: nil, sound: currentSound, limit: session.remaining(at: stamp), uptime: stamp)
        }
        UIApplication.shared.isIdleTimerDisabled = true
        model.soundscape.choose(currentSound)
    }

    private func pause() {
        guard running, !exiting else { return }
        hidden = false
        let stamp = now
        session.pause(at: stamp)
        model.journal.finish(visitID, uptime: stamp)
        UIApplication.shared.isIdleTimerDisabled = previousIdle
        model.soundscape.stop()
    }

    private func close() {
        guard !exiting else { return }
        model.journal.finish(visitID)
        exiting = true
        UIApplication.shared.isIdleTimerDisabled = previousIdle
        model.feedback(.close)
        model.soundscape.stop()
        dismiss()
    }
}
