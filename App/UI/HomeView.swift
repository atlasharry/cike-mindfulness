import SwiftUI

struct NowView: View {
    @Bindable var model: AppModel
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var pause: PresenceField.Pause?
    @State private var turnCount = 0
    @State private var showChoices = false
    @State private var selectingLength = false
    private var paper: PaperPalette { PaperPalette(scheme, tone) }
    private var animated: Bool { !reduced && model.preferences.motionEnabled }
    private var moving: Bool {
        animated && model.selectedTab == 0 && model.presentation.current == nil
            && model.routeMessage == nil && !showChoices && !selectingLength
    }

    var body: some View {
        GeometryReader { geo in
            let p = model.suggestion
            let width = geo.size.width
            let height = geo.size.height
            let wide = width > 570 && height < 465 && !type.isAccessibilitySize
            ScrollView {
                VStack(spacing: 0) {
                    header
                    if wide {
                        HStack(spacing: 12) {
                            art(p, height: max(180, height - 80))
                                .frame(width: width * 0.42)
                            VStack(spacing: 16) {
                                invitation(p)
                                actions(p)
                                choiceButton(p)
                            }
                        }
                        .padding(.horizontal, 18)
                    } else {
                        Spacer(minLength: 4)
                        art(p, height: type.isAccessibilitySize ? 158 :
                            min(width * 0.95, max(205, height * 0.47)))
                        Spacer(minLength: 12)
                        invitation(p)
                        Spacer(minLength: height < 660 ? 14 : 24)
                        actions(p)
                        if model.catalog.practices.count > 1 {
                            choiceButton(p).padding(.top, height < 650 ? 8 : 16)
                        }
                        Spacer(minLength: 16)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: height)
            }
            .scrollBounceBehavior(.basedOnSize).scrollIndicators(.hidden)
        }
        .background(paper.ground.ignoresSafeArea())
        .foregroundStyle(paper.ink)
        .toolbar(.hidden, for: .navigationBar)
        .onChange(of: model.suggestion.id) { _, _ in pause = nil }
        .onChange(of: model.selectedTab) { _, _ in pause = nil }
        .onChange(of: model.presentation.current) { _, destination in
            pause = nil
            if destination != nil { showChoices = false }
        }
        .sheet(isPresented: $showChoices) {
            PracticeChoices(model: model)
                .presentationDetents(type.isAccessibilitySize ? [.large] : [.height(460), .large])
                .presentationDragIndicator(.visible)
                .preferredColorScheme(model.colorScheme)
        }
    }

    private var header: some View {
        HStack(spacing: 9) {
            TideMark().frame(width: 24, height: 24).foregroundStyle(paper.accent)
            Text("此刻").font(.reading(23, relativeTo: .title2)).tracking(3)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            RoundAction(symbol: "chart.bar", title: "今天的停留") {
                model.selectedTab = 2
                model.journalRequest = UUID()
            }
            .accessibilityIdentifier("home.history")
            RoundAction(symbol: model.companion.isActive ? "lock.rectangle.fill" : "lock.rectangle",
                        title: "锁屏上的入口", filled: model.companion.isActive) {
                model.feedback(.selection)
                model.sheet = .companion
            }
            .accessibilityIdentifier("home.companion")
            .accessibilityValue(model.companion.isActive ? "陪伴已开启" : "查看小组件与陪伴")
        }
        .padding(.leading, 28).padding(.trailing, 16).padding(.top, 8)
    }

    private func art(_ practice: Practice, height: CGFloat) -> some View {
        PresenceField(scene: .init(practice.family), animated: moving,
                      interactive: model.selectedTab == 0 && model.presentation.current == nil &&
                         !showChoices && !selectingLength && model.routeMessage == nil,
                      haptics: model.preferences.surfaceFeedback, startPhase: 1.35,
                      turn: model.catalog.practices.count > 1 ? turn : nil, holdChanged: receivePause)
        .frame(height: height)
        .accessibilityIdentifier("home.lake")
        .accessibilityValue(practice.title)
        .id(practice.id)
        .transition(.opacity)
        .animation(animated ? .easeInOut(duration: 0.58) : nil, value: practice.id)
    }

    private func invitation(_ practice: Practice) -> some View {
        VStack(spacing: 15) {
            Text(practice.title)
                .font(.reading(30)).tracking(1.9)
                .accessibilityIdentifier("home.title").accessibilityAddTraits(.isHeader)
            BalancedText(pause == .began ? (animated ? practice.family.duringTouch : "感觉指尖，轻轻贴着屏幕。") :
                            pause == .released ? practice.family.afterTouch : (practice.homeText ?? practice.invitation))
                .font(.body.weight(.regular)).lineSpacing(5)
                .foregroundStyle(paper.secondary)
                .contentTransition(.opacity)
                .accessibilityIdentifier("home.anchor")
        }
        .frame(maxWidth: 480)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 28)
        .id(practice.id)
        .transition(animated ? InteractionMotion.replacingText : .identity)
        .animation(animated ? InteractionMotion.reading : nil, value: pause)
    }

    private func actions(_ p: Practice) -> some View {
        let saved = model.preferences.favoriteIDs.contains(p.id)
        let save = RoundAction(symbol: saved ? "bookmark.fill" : "bookmark",
                               title: saved ? "取消收藏" : "收藏练习", filled: saved) {
            withAnimation(animated ? InteractionMotion.selection : nil) { model.toggleFavorite(p.id) }
        }.accessibilityIdentifier("home.favorite")
        let swap = RoundAction(symbol: "arrow.triangle.2.circlepath", title: "换一个练习") { turn(1) }
            .rotationEffect(.degrees(animated ? Double(turnCount) * 180 : 0))
            .animation(animated ? .smooth(duration: 0.48) : nil, value: turnCount)
            .accessibilityIdentifier("home.change")
        let begin = Button { model.start(p) } label: {
            Text("开始练习").font(.body.weight(.medium)).tracking(1)
                .frame(minWidth: 90, minHeight: 54)
                .padding(.leading, 16).padding(.trailing, 10)
                .contentShape(Rectangle())
        }.buttonStyle(FastPressStyle()).accessibilityIdentifier("home.start")
        let menu = LengthMenu(model: model, presenting: { selectingLength = $0 })
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 13) {
                save
                HStack(spacing: 0) {
                    begin
                    Rectangle().fill(paper.onAccent.opacity(0.25)).frame(width: 1, height: 17)
                    menu.padding(.leading, 10).padding(.trailing, 17)
                }
                .foregroundStyle(paper.onAccent)
                .tint(paper.onAccent)
                .background(paper.accent, in: Capsule())
                .fixedSize()
                if model.catalog.practices.count > 1 { swap }
            }
            VStack(spacing: 8) {
                begin.padding(.vertical, 3).padding(.horizontal, 18)
                    .foregroundStyle(paper.onAccent).background(paper.accent, in: Capsule())
                HStack(spacing: 22) {
                    save
                    menu
                    if model.catalog.practices.count > 1 { swap }
                }
            }
        }
        .padding(.horizontal, 15)
    }

    @ViewBuilder private func choiceButton(_ p: Practice) -> some View {
        if model.catalog.practices.count > 1 {
            Button {
                model.feedback(.selection)
                showChoices = true
            } label: {
                HStack(spacing: 8) {
                    Text(model.feeling.map { $0.title + "  ·  " + p.family.title } ?? "按心情或感官选择")
                    Image(systemName: "chevron.down").font(.system(size: 10, weight: .medium))
                }
                .font(.subheadline).foregroundStyle(paper.secondary)
                .frame(minHeight: 44).contentShape(Rectangle())
            }.buttonStyle(FastPressStyle()).accessibilityIdentifier("home.choose")
        }
    }

    private func turn(_ direction: Int) {
        turnCount += direction
        withAnimation(animated ? .easeInOut(duration: 0.48) : nil) { model.anotherSuggestion(direction) }
    }
    private func receivePause(_ state: PresenceField.Pause) {
        pause = state == .cancelled ? nil : state
    }
}

struct PracticeChoices: View {
    @Bindable var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    @Environment(\.dynamicTypeSize) private var type
    private var paper: PaperPalette { PaperPalette(scheme, tone) }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 17) {
                HStack {
                    Text("此刻的心情").font(.reading(23, relativeTo: .title2)).accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button("确定") { dismiss() }
                        .foregroundStyle(paper.accent).frame(minWidth: 44, minHeight: 44)
                        .accessibilityIdentifier("home.choose.done")
                }
                let moodColumns = Array(repeating: GridItem(.flexible(), spacing: 5), count: type.isAccessibilitySize ? 2 : 5)
                LazyVGrid(columns: moodColumns, spacing: 6) {
                    ForEach(Feeling.allCases) { feeling in
                        let selected = model.feeling == feeling
                        Button { model.chooseFeeling(feeling) } label: {
                            Text(feeling.title).font(.body.weight(selected ? .semibold : .regular))
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .foregroundStyle(selected ? paper.onAccent : paper.ink)
                                .background(selected ? paper.accent : paper.wash, in: Capsule())
                        }
                        .buttonStyle(FastPressStyle()).accessibilityAddTraits(selected ? .isSelected : [])
                        .accessibilityIdentifier("home.feeling.\(feeling.rawValue)")
                    }
                }
                Divider().padding(.vertical, 5)
                HStack {
                    Text("从哪里开始").font(.reading(23, relativeTo: .title2)).accessibilityAddTraits(.isHeader)
                    Spacer()
                    if model.canReturnToSchedule {
                        Button("回到时段推荐") { model.returnToSchedule() }
                            .font(.subheadline).frame(minHeight: 44).foregroundStyle(paper.secondary)
                            .accessibilityIdentifier("home.restore")
                    }
                }
                let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: type.isAccessibilitySize ? 2 : 3)
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(model.catalog.availableFamilies) { family in
                        let chosen = model.suggestion.family == family
                        Button {
                            model.selectFamily(family)
                            dismiss()
                        } label: {
                            VStack(spacing: 4) {
                                FormStill(family: family).frame(width: 46, height: 46)
                                Text(family.title).font(.body.weight(chosen ? .semibold : .regular))
                                Capsule().fill(chosen ? paper.accent : .clear).frame(width: 20, height: 1.2)
                            }.frame(maxWidth: .infinity).contentShape(Rectangle())
                        }
                        .buttonStyle(FastPressStyle()).accessibilityLabel(family.title)
                        .accessibilityAddTraits(chosen ? .isSelected : []).accessibilityIdentifier("home.family.\(family.rawValue)")
                    }
                }

            }.padding(.horizontal, 25).padding(.top, 26).padding(.bottom, 25)
        }
        .presentationBackground(paper.ground).foregroundStyle(paper.ink).tint(paper.accent)
    }
}

struct OnboardingView: View {
    @Bindable var model: AppModel
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.dynamicTypeSize) private var size
    @State private var tried = false
    private var paper: PaperPalette { PaperPalette(scheme, tone) }
    private var animated: Bool { !reduce && model.preferences.motionEnabled && model.routeMessage == nil }

    var body: some View {
        GeometryReader { geo in
            let short = geo.size.height < 695
            ScrollView {
                VStack(spacing: 0) {
                    HStack(spacing: 9) {
                        TideMark().frame(width: 24, height: 24).foregroundStyle(paper.accent)
                        Text("此刻正念").font(.reading(19, relativeTo: .headline)).tracking(2)
                        Spacer(minLength: 4)
                        Button("跳过") { model.finishOnboarding() }.foregroundStyle(paper.secondary)
                            .buttonStyle(FastPressStyle()).font(.subheadline)
                            .frame(minWidth: 44, minHeight: 44).accessibilityIdentifier("onboarding.skip")
                    }.padding(.horizontal, 27).padding(.top, 9)
                    Spacer(minLength: 9)
                    PresenceField(scene: .breath, animated: animated, interactive: model.routeMessage == nil,
                                  haptics: model.preferences.surfaceFeedback, startPhase: 1.35, tap: {
                        withAnimation(animated ? .easeInOut(duration: 0.5) : nil) { tried = true }
                    }, label: "触摸花瓣")
                    .frame(height: size.isAccessibilitySize ? 160 : min(geo.size.width * 0.88, geo.size.height * 0.42))
                    .accessibilityIdentifier("onboarding.touch")
                    Spacer(minLength: 12)
                    VStack(spacing: 16) {
                        Text(tried ? "松开以后" : "停在这一刻")
                            .font(.reading(31)).tracking(2)
                            .accessibilityIdentifier("onboarding.response")
                        BalancedText(tried ? "再转一转，或者让它留在这里。\n留意指尖还剩下什么感觉。" :
                                        "拖动花瓣，看看它的另一面。\n松开，停在喜欢的角度。")
                            .font(.body).foregroundStyle(paper.secondary).lineSpacing(7)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .id(tried).transition(animated ? InteractionMotion.replacingText : .identity).padding(.horizontal, 24)
                    Spacer(minLength: short ? 22 : 42)
                    PrimaryButton(title: "进入此刻") {
                        model.haptic()
                        model.finishOnboarding()
                    }.accessibilityIdentifier("onboarding.start")
                    Toggle("轻触反馈", isOn: $model.preferences.hapticsEnabled)
                        .toggleStyle(.switch)
                        .font(.footnote).foregroundStyle(paper.secondary)
                        .fixedSize(horizontal: !size.isAccessibilitySize, vertical: true)
                        .padding(.top, 20).padding(.horizontal, 25)
                        .onChange(of: model.preferences.hapticsEnabled) { _, _ in model.feedback(.selection) }
                    Spacer(minLength: 22)
                }
                .multilineTextAlignment(.center).frame(minHeight: geo.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .foregroundStyle(paper.ink)
        .background(paper.ground.ignoresSafeArea())
    }
}
