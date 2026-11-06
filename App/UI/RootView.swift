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
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("完成") { model.sheet = nil }.accessibilityIdentifier("sheet.done") } }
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
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize
    private var palette: PaperPalette { PaperPalette(scheme) }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if typeSize.isAccessibilitySize {
                    invitation.padding(.top, 8)
                    startButton.padding(.bottom, 24)
                    subtitle
                    practiceMetadata
                    ContourField(family: model.suggestion.family)
                        .frame(height: 120).padding(.vertical, 8)
                    Text("不用多做什么，先回来一会儿。")
                        .font(.body).foregroundStyle(palette.secondary)
                } else {
                    Text("不用多做什么，先回来一会儿。")
                        .font(.body).foregroundStyle(palette.secondary).padding(.top, 8)
                    ContourField(family: model.suggestion.family)
                        .frame(height: 242).padding(.vertical, 8)
                    practiceMetadata
                    invitation
                    subtitle
                    startButton
                }
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "circle.dotted").font(.title3).padding(.top, 3)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(model.companion.isActive ? "静静陪伴，已经开启" : "让这一句，留在锁屏")
                            .font(.headline)
                        Text(model.companion.isActive ? "点开查看或结束陪伴" : "开启一次安静的 8 小时陪伴")
                            .font(.subheadline).foregroundStyle(palette.secondary)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").font(.footnote).padding(.top, 5)
                }
                .padding(.vertical, 24).contentShape(Rectangle())
                .onTapGesture { model.sheet = .companion }
                .accessibilityElement(children: .combine).accessibilityAddTraits(.isButton)
                .accessibilityAction { model.sheet = .companion }
                .accessibilityIdentifier("home.companion")
                Divider()
                Button { model.sheet = .widgetGuide } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "lock.rectangle")
                        Text("把提醒放到锁屏").font(.subheadline)
                        Spacer()
                        Image(systemName: "arrow.up.right").font(.footnote)
                    }.frame(minHeight: 60)
                }.accessibilityIdentifier("home.widgetGuide")
                if !model.records.isEmpty {
                    Divider().padding(.bottom, 24)
                    HStack {
                        Text("刚刚回来过").font(.headline)
                        Spacer()
                        Button("全部") { model.sheet = .history }.frame(minWidth: 44, minHeight: 44)
                    }
                    ForEach(Array(model.records.prefix(2))) { record in
                        RecordRow(record: record, catalog: model.catalog).padding(.vertical, 8)
                    }
                }
            }.padding(.horizontal, 24).padding(.bottom, 32)
        }
        .background(palette.ground).foregroundStyle(palette.ink)
        .navigationTitle("此刻")
    }

    private var invitation: some View {
        Text(model.suggestion.invitation)
            .font(.system(.largeTitle, design: .serif)).fontWeight(.medium)
            .fixedSize(horizontal: false, vertical: true).padding(.bottom, 10)
    }
    private var subtitle: some View {
        Text(model.suggestion.subtitle)
            .font(.body).lineSpacing(4).foregroundStyle(palette.secondary)
            .padding(.bottom, 24)
    }
    private var practiceMetadata: some View {
        HStack(spacing: 8) {
            Image(systemName: model.suggestion.family.symbol)
            Text(model.suggestion.family.title)
            Text("·")
            Text("\(model.suggestion.durationSeconds) 秒")
        }.font(.subheadline).foregroundStyle(palette.secondary).padding(.bottom, 12)
    }
    private var startButton: some View {
        PrimaryButton(title: "开始这一刻") { model.start(model.suggestion) }
            .accessibilityIdentifier("home.start")
    }
}

struct OnboardingView: View {
    @Bindable var model: AppModel
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    ContourField(family: .sight).frame(height: 230)
                    Text("从忙碌里，\n回来一小会儿。")
                        .font(.system(.largeTitle, design: .serif)).fontWeight(.medium)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("感受手心，听见声音，或只是看一眼窗外。留一点位置，给正在发生的生活。")
                        .font(.body).lineSpacing(7).foregroundStyle(PaperPalette(scheme).secondary)
                    Divider()
                    Label("每次 20–60 秒，随时可以停下", systemImage: "leaf")
                    Label("锁屏轻轻提醒，不发定时通知", systemImage: "lock.rectangle")
                    Label("不必平静，也不必改变呼吸", systemImage: "wind")
                    PrimaryButton(title: "就从此刻开始") { model.finishOnboarding() }
                        .accessibilityIdentifier("onboarding.start")
                    Text("锁屏小组件和陪伴，都可以稍后再设置。")
                        .font(.footnote).foregroundStyle(PaperPalette(scheme).secondary)
                }.padding(24)
            }.background(PaperPalette(scheme).ground).foregroundStyle(PaperPalette(scheme).ink)
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("跳过介绍") { model.finishOnboarding() }.accessibilityIdentifier("onboarding.skip") } }
                .navigationTitle("此刻正念").navigationBarTitleDisplayMode(.inline)
        }.tint(PaperPalette(scheme).moss)
    }
}
