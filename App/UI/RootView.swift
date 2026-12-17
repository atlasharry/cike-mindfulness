import SwiftUI

struct RootView: View {
    @Bindable var model: AppModel
    @State private var poses = ModelPoses()

    @Environment(\.colorScheme) private var scheme
    private var page: PageTone { .section(model.selectedTab) }
    private var accent: Color { PaperPalette(model.colorScheme ?? scheme, page).accent }
    private func tone(for destination: AppPresentation) -> PageTone {
        if case .practice(let id) = destination, let p = model.catalog.routablePractice(id: id) { return .form(p.family) }
        if destination == .sit { return .lake }
        return .apricot
    }

    var body: some View {
        TabView(selection: $model.selectedTab) {
            NavigationStack { NowView(model: model) }
                .environment(\.pageTone, .apricot)
                .tabItem { Label("此刻", systemImage: "circle.dotted") }.tag(0)
                .accessibilityIdentifier("tab.now")
            NavigationStack { LibraryView(model: model).id(model.resetRevision) }
                .environment(\.pageTone, .sky)
                .tabItem { Label("练习", systemImage: "book") }.tag(1)
                .accessibilityIdentifier("tab.library")
            NavigationStack { SitSetup(model: model) }
                .environment(\.pageTone, .lake)
                .tabItem { Label("静坐", systemImage: "water.waves") }.tag(3)
                .accessibilityIdentifier("tab.sit")
            NavigationStack { JournalView(model: model) }
                .environment(\.pageTone, .clay)
                .tabItem { Label("我的", systemImage: "person.crop.circle") }.tag(2)
                .accessibilityIdentifier("tab.journal")
        }
        .environment(\.modelPoses, poses)
        .environment(\.animateInteractions, model.preferences.motionEnabled)
        .onChange(of: model.preferences.hasCompletedOnboarding) { _, done in if !done { poses = ModelPoses() } }
        .onChange(of: model.selectedTab) { _, _ in model.feedback(.selection) }
        .tint(accent)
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
            .environment(\.modelPoses, poses)
            .environment(\.animateInteractions, model.preferences.motionEnabled)
            .tint(accent)
            .environment(\.pageTone, page)
            .preferredColorScheme(model.colorScheme)
            .onAppear { model.presentationDidAppear(.sheet(sheet)) }
            .routeErrorAlert(model: model)
        }
        .fullScreenCover(item: $model.cover, onDismiss: model.presentationDidDismiss) { destination in
            Group {
                switch destination {
                case .onboarding: OnboardingView(model: model)
                case .sit: SittingView(model: model)
                case .practice(let id):
                    if let practice = model.catalog.routablePractice(id: id) { PracticeView(model: model, practice: practice) }
                case .sheet: EmptyView()
                }
            }
            .environment(\.modelPoses, poses)
            .environment(\.animateInteractions, model.preferences.motionEnabled)
            .tint(PaperPalette(model.colorScheme ?? scheme, tone(for: destination)).accent)
            .environment(\.pageTone, tone(for: destination))
            .preferredColorScheme(model.colorScheme)
            .onAppear { model.presentationDidAppear(destination) }
            .onDisappear {
                model.soundscape.isChoosing = false
                model.soundscape.stop()
            }
            .routeErrorAlert(model: model, isPresentedHere: destination == .onboarding)
        }
        .routeErrorAlert(model: model, isPresentedHere: model.presentation.current == nil && !model.presentation.isDismissing)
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
