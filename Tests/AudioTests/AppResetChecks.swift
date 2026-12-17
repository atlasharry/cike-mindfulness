import Foundation

extension Checks {
    @MainActor static func checkReset() async throws {
        let suite = "test.cike.reset." + UUID().uuidString
        let preferences = UserDefaults(suiteName: suite)!
        defer { preferences.removePersistentDomain(forName: suite) }
        let store = LocalStore(defaults: preferences)
        store.preferences.hasCompletedOnboarding = true
        let content = try PracticeCatalog(
            practicesData: Data(contentsOf: URL(fileURLWithPath: "Shared/Resources/practices.json")),
            sourcesData: Data(contentsOf: URL(fileURLWithPath: "Shared/Resources/sources.json"))
        )
        let companion = CompanionService()
        let model = AppModel(catalog: content, store: store, companion: companion)
        precondition(model.presentation.current == nil && model.catalog.practices.count == 66)
        // Exercise the actual AppModel feedback dispatch against the simulated
        // UIKit boundary, including an independent breath preference.
        let types: [AppModel.Feedback] = [.selection, .open, .returnTouch, .save, .close]
        for type in types { model.feedback(type) }
        precondition(UISelectionFeedbackGenerator.count == 1)
        precondition(UIImpactFeedbackGenerator.impacts.map { $0.0 } == [.soft, .soft, .light, .soft])
        precondition(UIImpactFeedbackGenerator.impacts.map { $0.1 } == [0.54, 0.72, 0.65, 0.32])
        UIApplication.shared.applicationState = .inactive
        for type in types { model.feedback(type) }
        UIApplication.shared.applicationState = .active
        model.selectedTab = 1
        model.preferences.appearance = .dark
        model.preferences.hapticsEnabled = false
        model.preferences.breathingHapticsEnabled = true
        model.chooseFeeling(.tense)
        model.selectFamily(.breath)
        precondition(model.suggestion.family == .breath && model.suggestion.id == "breath-rest")
        for type in types { model.feedback(type) }
        precondition(UISelectionFeedbackGenerator.count == 1 && UIImpactFeedbackGenerator.impacts.count == 4)
        print("PASS: choice, entry, water, bookmark and lift events, no disabled or inactive impacts")
        model.sitSound = .rain
        model.sitBell = true
        model.preferences.practiceLength = .five
        model.preferences.timePicture = .current
        model.toggleFavorite("hands-contact")
        model.recordOpened(sessionID: UUID(), practiceID: "hands-contact", at: Date())
        let before = model.resetRevision
        model.selectedTab = 2
        model.selectedTab = 1
        precondition(model.resetRevision == before && model.records.count == 1 && model.preferences.favoriteIDs.count == 1)
        model.selectedTab = 2
        model.reset()
        precondition(model.resetRevision == before + 1 && model.selectedTab == 0)
        precondition(model.feeling == nil && !model.canReturnToSchedule)
        precondition(model.sitSound == nil && model.preferences.practiceLength == .minute && model.preferences.timePicture == .petals && !model.sitBell)
        precondition(model.presentation.current == .onboarding && model.records.isEmpty && model.preferences.favoriteIDs.isEmpty)
        precondition(model.preferences.hapticsEnabled && model.preferences.breathingHapticsEnabled)
        precondition(model.preferences.appearance == .system)
        precondition(model.suggestion.id == content.suggested(at: model.now).id)
        let fresh = LocalStore(defaults: preferences)
        precondition(!fresh.preferences.hasCompletedOnboarding && fresh.records.isEmpty && fresh.preferences.favoriteIDs.isEmpty)
        model.presentationDidAppear(.onboarding)
        model.finishOnboarding()
        model.presentationDidDismiss()
        model.selectedTab = 1
        let all = model.catalog.matching("", in: model.catalog.practices)
        precondition(all.count == 66 && model.preferences.hasCompletedOnboarding)
        model.start(all.first { $0.id == "feet-ground" }!)
        precondition(model.presentation.current == .practice("feet-ground"))
        for _ in 0..<50 where !companion.ended { try await Task.sleep(for: .milliseconds(10)) }
        precondition(companion.ended)
        print("PASS: real AppModel reset, independent defaults, audio, favorites, mood + sense, history, library revision, 66 practices after onboarding, route to feet-ground")
    }
}
