import SwiftUI

struct RootView: View {
    @Bindable var model: AppModel

    var body: some View {
        TabView(selection: $model.selectedTab) {
            NavigationStack { NowView(model: model) }
                .tabItem { Label("此刻", systemImage: "circle.lefthalf.filled") }.tag(0)
                .accessibilityIdentifier("tab.now")
            NavigationStack { LibraryView(model: model) }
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
        }
        .alert("暂时无法打开", isPresented: Binding(get: { model.routeMessage != nil }, set: { if !$0 { model.routeMessage = nil } })) {
            Button("好") { model.routeMessage = nil }
        } message: { Text(model.routeMessage ?? "") }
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
    }
    private var fieldHandoffAllowed: Bool { !reduceMotion && model.preferences.motionEnabled }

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
                    familySelection
                        .padding(.top, 24)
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
                    let handoffAllowed = fieldHandoffAllowed
                    ZStack {
                        PresenceField(family: model.suggestion.family, presentation: .invitation, animated: fieldAnimated)
                            .keyframeAnimator(initialValue: CGFloat.zero, trigger: model.suggestion.family) { field, displacement in
                                field
                                    .offset(x: handoffAllowed ? displacement * 20 : 0,
                                            y: handoffAllowed ? displacement * 10 : 0)
                                    .opacity(handoffAllowed ? 1 - displacement * 0.35 : 1)
                            } keyframes: { _ in
                                LinearKeyframe(CGFloat(1), duration: 0.01)
                                CubicKeyframe(CGFloat(0), duration: 0.39)
                            }
                    }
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
        ForEach(PracticeFamily.allCases) { family in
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
                        PresenceField(family: .hands, presentation: .invitation, animated: model.preferences.motionEnabled)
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
