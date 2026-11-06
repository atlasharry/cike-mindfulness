import SwiftUI
import OSLog

@main
struct NowMindfulApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var model: AppModel

    init() {
        let arguments = ProcessInfo.processInfo.arguments
        let isUITesting = arguments.contains("--ui-testing")
        let defaults = isUITesting
            ? UserDefaults(suiteName: "com.local.cikemindfulness.uitesting")!
            : .standard
        if isUITesting && arguments.contains("--reset-state") {
            defaults.removePersistentDomain(forName: "com.local.cikemindfulness.uitesting")
        }
        let store = LocalStore(defaults: defaults)
        if arguments.contains("--skip-onboarding") {
            var preferences = store.preferences
            preferences.hasCompletedOnboarding = true
            store.preferences = preferences
        }
        let catalog: PracticeCatalog
        do {
            catalog = try PracticeCatalog.load()
        } catch {
            Logger(subsystem: "com.local.cikemindfulness", category: "catalog")
                .error("Bundled practice catalog unavailable; using offline fallback: \(String(describing: error), privacy: .public)")
            catalog = .fallback
        }
        _model = State(initialValue: AppModel(
            catalog: catalog,
            store: store,
            companion: CompanionService()
        ))
    }

    var body: some Scene {
        WindowGroup {
            RootView(model: model)
                .onOpenURL { model.handle(url: $0) }
                .onChange(of: scenePhase, initial: true) { _, phase in
                    if phase == .active {
                        Task { await model.becameActive() }
                    } else { model.becameInactive() }
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in model.systemTimeChanged() }
                .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in model.systemTimeChanged() }
        }
    }
}
