import SwiftUI

struct RootView: View {
    @Bindable var model: AppModel

    var body: some View {
        TabView(selection: $model.selectedTab) {
            NavigationStack { NowView(model: model) }
                .tabItem { Label("此刻", systemImage: "circle.lefthalf.filled") }.tag(0)
                .accessibilityIdentifier("tab.now")
            NavigationStack { LibraryView(model: model).id(model.resetRevision) }
                .tabItem { Label("练习", systemImage: "square.stack") }.tag(1)
                .accessibilityIdentifier("tab.library")
            NavigationStack { SettingsView(model: model) }
                .tabItem { Label("设置", systemImage: "slider.horizontal.3") }.tag(2)
                .accessibilityIdentifier("tab.settings")
        }
        .tint(Color("AccentColor"))
        .preferredColorScheme(model.colorScheme)
        .sheet(item: $model.sheet, onDismiss: model.presentationDidDismiss) { sheet in
            NavigationStack {
                Group {
                    switch sheet {
                    case .companion: CompanionView(model: model)
                    case .widgetGuide: WidgetGuideView()
                    case .evidence: EvidenceView(catalog: model.catalog)
                    case .privacy: PrivacyView()
                    case .history: HistoryView(model: model)
                    }
                }
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("关闭") { model.sheet = nil }.accessibilityIdentifier("sheet.done") } }
            }
            .tint(Color("AccentColor"))
            .preferredColorScheme(model.colorScheme)
            .onAppear { model.presentationDidAppear(.sheet(sheet)) }
            .routeErrorAlert(model: model)
        }
        .fullScreenCover(item: $model.cover, onDismiss: model.presentationDidDismiss) { destination in
            Group {
                switch destination {
                case .onboarding: OnboardingView(model: model)
                case .practice(let id):
                    if let practice = model.catalog.routablePractice(id: id) { PracticeView(model: model, practice: practice) }
                case .sheet: EmptyView()
                }
            }
            .tint(Color("AccentColor"))
            .preferredColorScheme(model.colorScheme)
            .onAppear { model.presentationDidAppear(destination) }
            .routeErrorAlert(model: model, isPresentedHere: destination == .onboarding)
        }
        .routeErrorAlert(model: model, isPresentedHere: model.presentation.current == nil && !model.presentation.isDismissing)
    }
}

struct NowView: View {
    @Bindable var model: AppModel
    @Namespace private var familySelectionNamespace
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var palette: PaperPalette { PaperPalette(scheme) }
    private var needsLargeStandardReadingScrim: Bool {
        typeSize == .xxLarge || typeSize == .xxxLarge
    }
    private var fieldAnimated: Bool {
        model.preferences.motionEnabled && model.selectedTab == 0 && model.presentation.current == nil
            && model.routeMessage == nil
    }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    presenceEntry
                        .padding(.bottom, typeSize.isAccessibilitySize ? 28 : 42)
                    InvitationText(anchor: model.suggestion.anchorText,
                                   support: model.suggestion.supportText,
                                   anchorID: "home.anchor", supportID: "home.support")
                        .background {
                            if needsLargeStandardReadingScrim {
                                palette.ground
                                    .overlay(alignment: .bottom) {
                                        LinearGradient(colors: [palette.ground, .clear],
                                                       startPoint: .top, endPoint: .bottom)
                                            .frame(height: 32)
                                            .offset(y: 32)
                                    }
                                    .padding(.horizontal, -28)
                                    .allowsHitTesting(false)
                                    .accessibilityHidden(true)
                            }
                        }
                        .accessibilitySortPriority(2)
                    PrimaryButton(title: "留在这里") { model.start(model.suggestion) }
                        .padding(.top, 24)
                        .accessibilityIdentifier("home.start")
                        .accessibilitySortPriority(1)
                    Spacer(minLength: typeSize.isAccessibilitySize ? 32 : 100)
                    if model.catalog.availableFamilies.count > 1 {
                        familySelection
                            .padding(.top, 24)
                    }
                }
                .padding(.horizontal, 28)
                .padding(.top, 12)
                .padding(.bottom, 24)
                .frame(maxWidth: 620, alignment: .leading)
                .frame(minHeight: geometry.size.height, alignment: .topLeading)
                .frame(maxWidth: .infinity)
            }
            .background {
                if !typeSize.isAccessibilitySize {
                    HomeFieldHandoff(family: model.suggestion.family, animated: fieldAnimated)
                        .overlay(alignment: .top) {
                            LinearGradient(stops: [
                                .init(color: palette.ground, location: 0),
                                .init(color: palette.ground.opacity(0.96), location: 0.35),
                                .init(color: palette.ground.opacity(0), location: 0.69)
                            ], startPoint: .top, endPoint: .bottom)
                        }
                        .clipped()
                }
            }
        }
        .background(palette.ground)
        .foregroundStyle(palette.ink)
        .navigationTitle("此刻正念")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(palette.ground, for: .navigationBar)
    }

    private var presenceEntry: some View {
        Button { model.sheet = .companion } label: {
            HStack(alignment: .center, spacing: 10) {
                Image(systemName: "lock.rectangle")
                    .font(.body)
                    .accessibilityHidden(true)
                Text("锁屏上的一句话").font(.subheadline)
                Spacer(minLength: 4)
                if model.companion.isActive {
                    Text("陪伴中").font(.caption)
                }
                Image(systemName: "chevron.right").font(.caption.weight(.medium))
                    .accessibilityHidden(true)
            }
            .foregroundStyle(palette.accent)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(FastPressStyle(pressedScale: 0.985))
        .accessibilityValue(model.companion.isActive ? "陪伴已开启" : "查看小组件与陪伴")
        .accessibilityIdentifier("home.companion")
    }

    private var familySelection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("换一个落点").font(.subheadline).foregroundStyle(palette.secondary)
            if typeSize.isAccessibilitySize {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 136), spacing: 8)], alignment: .leading, spacing: 8) {
                    familyButtons
                }
            } else {
                HStack(spacing: 2) { familyButtons }
            }
        }
        .padding(.top, 12)
        .background {
            LinearGradient(colors: [palette.ground.opacity(0), palette.ground.opacity(0.94), palette.ground], startPoint: .top, endPoint: .bottom)
                .padding(.horizontal, -28).padding(.top, -28).padding(.bottom, -24)
        }
        .animation(reduceMotion ? nil : InteractionMotion.selection, value: model.suggestion.family)
    }

    @ViewBuilder private var familyButtons: some View {
        ForEach(model.catalog.availableFamilies) { family in
            let selected = model.suggestion.family == family
            Button {
                guard !selected else { return }
                model.selectFamily(family)
            } label: {
                VStack(spacing: 7) {
                    Image(systemName: family.symbol).font(.body)
                        .scaleEffect(selected && !reduceMotion ? 1.16 : 1)
                    Text(family.title).font(.caption)
                }
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, minHeight: 62)
                .foregroundStyle(selected ? palette.accent : palette.secondary)
                .background {
                    if selected {
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .fill(palette.accent.opacity(scheme == .dark ? 0.18 : 0.12))
                            .matchedGeometryEffect(id: "selected-family", in: familySelectionNamespace)
                    }
                }
                .contentShape(RoundedRectangle(cornerRadius: 15))
            }
            .buttonStyle(FastPressStyle(pressedScale: 0.93))
            .accessibilityLabel(family.title)
            .accessibilityAddTraits(selected ? .isSelected : [])
            .accessibilityIdentifier("home.family.\(family.rawValue)")
        }
    }
}

/// Text and Start use the current suggestion immediately. Only the artwork overlaps.
private struct HomeFieldHandoff: View {
    let family: PracticeFamily
    let animated: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var scheme
    @State private var settledFamily: PracticeFamily
    @State private var blend: Blend?
    @State private var revision = 0

    init(family: PracticeFamily, animated: Bool) {
        self.family = family
        self.animated = animated
        _settledFamily = State(initialValue: family)
    }

    private var permitted: Bool { animated && !reduceMotion && scenePhase == .active }

    var body: some View {
        let transition = permitted ? blend : nil
        let families = transition.map { [$0.back, $0.front] } ?? [permitted ? settledFamily : family]
        let ground = PaperPalette(scheme).ground
        return KeyframeAnimator(initialValue: 0.0, trigger: revision) { progress in
            ZStack {
                ForEach(families, id: \.self) { item in
                    ZStack {
                        ground
                        PresenceField(family: item, presentation: .invitation, animated: animated)
                    }
                    .opacity(item == transition?.front ? transition?.opacity(at: progress) ?? 1 : 1)
                    .transition(.identity)
                }
            }
        } keyframes: { _ in
            MoveKeyframe(0.0)
            LinearKeyframe(1.0, duration: transition?.duration ?? 0.60)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: family) { _, selected in select(selected) }
        .onChange(of: permitted) { _, allowed in if !allowed { settle(family) } }
        .onDisappear { settle(family) }
        .task(id: transition?.id) {
            guard let transition else { return }
            let deadline = transition.start.advanced(by: .seconds(transition.duration + 1.0 / 30))
            do { try await ContinuousClock().sleep(until: deadline) } catch { return }
            guard !Task.isCancelled, blend?.id == transition.id else { return }
            settle(transition.destination)
        }
    }

    private func select(_ selected: PracticeFamily) {
        guard permitted else { settle(selected); return }
        let now = ContinuousClock().now
        let next: Blend
        if let previous = blend {
            let opacity = previous.opacity(at: now)
            if selected == previous.back || selected == previous.front {
                let target = selected == previous.front ? 1.0 : 0.0
                guard abs(target - opacity) > 0.001 else { settle(selected); return }
                next = Blend(back: previous.back, front: previous.front, initial: opacity, target: target,
                             start: now, hold: 0, fade: max(0.20, 0.50 * abs(target - opacity)))
            } else {
                // Keep the dominant live field when a third family interrupts the blend.
                let survivor = opacity >= 0.5 ? previous.front : previous.back
                next = Blend(back: survivor, front: selected, start: now)
            }
        } else {
            guard selected != settledFamily else { return }
            next = Blend(back: settledFamily, front: selected, start: now)
        }
        blend = next
        revision += 1
    }

    private func settle(_ selected: PracticeFamily) {
        settledFamily = selected
        blend = nil
    }

    private struct Blend {
        let id = UUID()
        let back: PracticeFamily
        let front: PracticeFamily
        var initial = 0.0
        var target = 1.0
        let start: ContinuousClock.Instant
        var hold = 0.09
        var fade = 0.51
        var duration: Double { hold + fade }
        var destination: PracticeFamily { target == 1 ? front : back }

        func opacity(at progress: Double) -> Double {
            let t = min(1, max(0, (progress * duration - hold) / fade))
            return initial + (target - initial) * t * t * (3 - 2 * t)
        }

        func opacity(at now: ContinuousClock.Instant) -> Double {
            let elapsed = start.duration(to: now).components
            let seconds = Double(elapsed.seconds) + Double(elapsed.attoseconds) / 1e18
            return opacity(at: seconds / duration)
        }
    }
}

struct OnboardingView: View {
    @Bindable var model: AppModel
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize
    private var palette: PaperPalette { PaperPalette(scheme) }

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        Text("先感觉一下，\n自己就在这里。")
                            .font(.title.weight(.regular)).lineSpacing(7)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("手的接触、身边的声音，或眼前的一点颜色。选一个方便的落点，就可以停留。")
                            .font(.body).lineSpacing(6).foregroundStyle(palette.secondary)
                        PrimaryButton(title: "就从此刻开始") { model.finishOnboarding() }
                            .accessibilityIdentifier("onboarding.start")
                        Spacer(minLength: typeSize.isAccessibilitySize ? 24 : 170)
                        VStack(alignment: .leading, spacing: 14) {
                            Text("按自己的方式，随时离开。")
                            Text("锁屏也可以留一句安静的提醒。")
                        }.font(.subheadline).foregroundStyle(palette.secondary)
                    }
                    .padding(.horizontal, 28).padding(.top, 44).padding(.bottom, 32)
                    .frame(maxWidth: 620, alignment: .leading)
                    .frame(minHeight: geometry.size.height, alignment: .topLeading)
                    .frame(maxWidth: .infinity)
                }
                .background {
                    if !typeSize.isAccessibilitySize {
                        PresenceField(family: .hands, presentation: .invitation,
                                      animated: model.preferences.motionEnabled && model.routeMessage == nil)
                    }
                }
            }
            .background(palette.ground).foregroundStyle(palette.ink)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("跳过介绍") { model.finishOnboarding() }
                        .frame(minHeight: 44).accessibilityIdentifier("onboarding.skip")
                }
            }
            .navigationTitle("此刻正念").navigationBarTitleDisplayMode(.inline)
        }.tint(Color("AccentColor"))
    }
}


@MainActor
extension View {
    func routeErrorAlert(model: AppModel, isPresentedHere: Bool = true) -> some View {
        alert("暂时无法打开", isPresented: Binding(
            get: { isPresentedHere && model.routeMessage != nil },
            set: { if !$0 && isPresentedHere { model.routeMessage = nil } }
        )) {
            Button("好") { model.routeMessage = nil }
        } message: {
            Text(model.routeMessage ?? "")
        }
    }
}
