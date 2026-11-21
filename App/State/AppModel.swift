import Foundation
import Observation
import SwiftUI
import UIKit

@MainActor @Observable
final class AppModel {
    let catalog: PracticeCatalog
    let store: LocalStore
    let companion: CompanionService
    var preferences: UserPreferences { didSet { store.preferences = preferences } }
    var records: [PracticeRecord]
    var selectedTab = 0
    private(set) var resetRevision = 0
    private(set) var presentation: PresentationCoordinator
    @ObservationIgnored private var suggestionTimer: Timer?
    @ObservationIgnored private var isForeground = false
    var sheet: AppSheet? {
        get { if case .sheet(let sheet) = presentation.current { return sheet }; return nil }
        set {
            if let newValue { presentation.present(.sheet(newValue)) }
            else { presentation.dismiss() }
        }
    }
    var cover: AppPresentation? {
        get { if case .sheet = presentation.current { return nil }; return presentation.current }
        set { if newValue == nil { presentation.dismiss() } }
    }
    var routeMessage: String?
    var now = Date()
    private var homeSelection = HomePracticeSelection()

    init(catalog: PracticeCatalog, store: LocalStore, companion: CompanionService) {
        self.catalog = catalog
        self.store = store
        self.companion = companion
        preferences = store.preferences
        records = Array(store.records.reversed())
        presentation = PresentationCoordinator(initial: store.preferences.hasCompletedOnboarding ? nil : .onboarding)
    }

    var suggestion: Practice {
        homeSelection.suggestion(in: catalog, at: now)
    }
    func selectFamily(_ family: PracticeFamily) {
        homeSelection.select(family, in: catalog, at: now)
    }
    var colorScheme: ColorScheme? {
        switch preferences.appearance { case .system: nil; case .light: .light; case .dark: .dark }
    }
    func finishOnboarding() {
        preferences.hasCompletedOnboarding = true
        if presentation.current == .onboarding { presentation.dismiss() }
    }
    func presentationDidAppear(_ destination: AppPresentation) { presentation.didAppear(destination) }
    func presentationDidDismiss() {
        if let route = presentation.didDismiss() { apply(route) }
    }
    func toggleFavorite(_ id: String) {
        if preferences.favoriteIDs.contains(id) { preferences.favoriteIDs.remove(id) }
        else { preferences.favoriteIDs.insert(id) }
    }
    func start(_ practice: Practice) { presentation.present(.practice(practice.id)) }
    func recordOpened(sessionID: UUID, practiceID: String, at date: Date) {
        store.append(.opened(id: sessionID, practiceID: practiceID, at: date))
        records = Array(store.records.reversed())
    }
    func removeRecord(_ id: UUID) {
        store.removeRecord(id: id)
        records = Array(store.records.reversed())
    }
    func clearHistory() { store.clearHistory(); records = Array(store.records.reversed()) }
    func reset() {
        store.reset()
        resetRevision += 1
        preferences = store.preferences
        records = Array(store.records.reversed())
        selectedTab = 0
        homeSelection = HomePracticeSelection()
        presentation.present(.onboarding)
        Task { await companion.end() }
    }
    func handle(url: URL) {
        guard let route = AppRoute(url: url) else { return }
        if case .practice(let id) = route, catalog.routablePractice(id: id) == nil {
            routeMessage = "这个练习暂时找不到，你可以继续留在这里。"
            return
        }
        routeMessage = nil
        preferences.hasCompletedOnboarding = true
        if let ready = presentation.request(route) { apply(ready) }
    }
    private func apply(_ route: AppRoute) {
        switch route {
        case .practice(let id):
            presentation.present(.practice(id))
        case .companion: presentation.present(.sheet(.companion))
        case .widgetGuide: presentation.present(.sheet(.widgetGuide))
        }
    }
    func becameActive() async {
        isForeground = true
        refreshSuggestion()
        await companion.refresh()
    }
    func becameInactive() {
        isForeground = false
        suggestionTimer?.invalidate()
        suggestionTimer = nil
    }
    func systemTimeChanged() { if isForeground { refreshSuggestion() } }
    private func refreshSuggestion() {
        now = Date()
        suggestionTimer?.invalidate()
        // One foreground timer at the next civil period boundary, including DST.
        guard let boundary = PracticeSchedule.moments(from: now, days: 2, catalog: catalog).dropFirst().first?.date else { return }
        let timer = Timer(fire: boundary, interval: 0, repeats: false) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.isForeground else { return }
                self.refreshSuggestion()
            }
        }
        suggestionTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }
    func haptic() {
        guard preferences.hapticsEnabled else { return }
        UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.45)
    }
}
