import Foundation
import Observation
import SwiftUI
#if os(iOS)
import UIKit
#endif

@MainActor @Observable
final class AppModel {
    let catalog: PracticeCatalog
    let store: LocalStore
    var journal: PracticeJournal { store.journal }
    private(set) var currentOccasion: Occasion?
    private var sceneRequestID: String?
    var journalRequest: UUID?
    let companion: CompanionService
    let soundscape = Soundscape()
    // The last sit configuration is only remembered while the app is open.
    var sitSound: Ambience?
    var sitBell = false
    func beginSit() { presentation.present(.sit) }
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
    private(set) var feeling: Feeling?
    var canReturnToSchedule: Bool { homeSelection.hasManualChoice }

    func returnToSchedule() {
        feeling = nil
        homeSelection.choose(nil, in: catalog)
        feedback(.selection)
    }

    func chooseFeeling(_ choice: Feeling) {
        feeling = feeling == choice ? nil : choice
        homeSelection.choose(feeling, in: catalog)
        feedback(.selection)
    }

    func anotherSuggestion(_ direction: Int = 1) {
        homeSelection.advance(feeling: feeling, in: catalog, at: now, direction: direction)
        feedback(.selection)
    }

    func selectFamily(_ family: PracticeFamily) {
        feedback(.selection)
        homeSelection.select(family, in: catalog, at: now, feeling: feeling)
    }
    var colorScheme: ColorScheme? {
        switch preferences.appearance { case .system: nil; case .light: .light; case .dark: .dark }
    }
    private(set) var favoritesOnArrival = false
    func browseFavorites() {
        favoritesOnArrival = true
        resetRevision += 1
        selectedTab = 1
    }
    func browseAll() {
        favoritesOnArrival = false
        resetRevision += 1
        selectedTab = 1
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
        feedback(preferences.favoriteIDs.contains(id) ? .save : .selection)
    }
    func start(_ practice: Practice, in scene: Occasion? = nil) {
        currentOccasion = scene
        sceneRequestID = practice.id
        presentation.present(.practice(practice.id))
    }

    func occasion(for id: String) -> Occasion? {
        sceneRequestID == id ? currentOccasion : nil
    }

    func reopen(_ visit: JournalVisit) {
        if let id = visit.practiceID {
            guard let practice = catalog.routablePractice(id: id) else { return }
            start(practice, in: visit.occasion)
        } else {
            sitSound = visit.sound
            beginSit()
        }
    }

    func removeVisit(_ id: UUID) {
        journal.remove(id)
        removeRecord(id)
    }

    func clearVisits() {
        journal.clear()
        clearHistory()
    }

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
        soundscape.reset()
        sitSound = nil
        sitBell = false
        store.reset()
        favoritesOnArrival = false
        resetRevision += 1
        preferences = store.preferences
        records = Array(store.records.reversed())
        selectedTab = 0
        feeling = nil
        homeSelection = HomePracticeSelection()
        currentOccasion = nil
        sceneRequestID = nil
        presentation.present(.onboarding)
        Task { await companion.end() }
    }
    func handle(url: URL) {
        guard let route = AppRoute(url: url) else { return }
        soundscape.isChoosing = false
        if case .practice(let id) = route, catalog.routablePractice(id: id) == nil {
            routeMessage = "这个练习暂时找不到，你可以继续留在这里。"
            return
        }
        routeMessage = nil
        if route == .now {
            // Reopening an active exercise or sit keeps its in-progress time.
            if case .practice = presentation.current { return }
            if presentation.current == .sit { return }
        }
        preferences.hasCompletedOnboarding = true
        if let ready = presentation.request(route) { apply(ready) }
    }
    private func apply(_ route: AppRoute) {
        switch route {
        case .practice(let id):
            currentOccasion = nil
            sceneRequestID = id
            presentation.present(.practice(id))
        case .now: selectedTab = 0
        case .companion: presentation.present(.sheet(.companion))
        case .widgetGuide: presentation.present(.sheet(.widgetGuide))
        }
    }
    func becameActive() async {
        isForeground = true
        refreshSuggestion()
        await companion.refresh()
        if isForeground, preferences.quickReturnEnabled, !companion.isActive {
            await companion.ensureReturn()
        }
    }

    func setQuickReturn(_ enabled: Bool) {
        preferences.quickReturnEnabled = enabled
        Task { @MainActor in
            guard preferences.quickReturnEnabled == enabled else { return }
            if enabled && isForeground { await companion.ensureReturn() }
            else if !enabled { await companion.end() }
        }
    }

    func becameInactive() {
        journal.finish()
        soundscape.stopImmediately()
        isForeground = false
        suggestionTimer?.invalidate()
        suggestionTimer = nil
    }
    func systemTimeChanged() { if isForeground { refreshSuggestion() } }
    private func refreshSuggestion() {
        now = Date()
        suggestionTimer?.invalidate()
        // One foreground timer at the next civil period boundary, including DST.
        guard let boundary = nextHomeChange(after: now) else { return }
        let timer = Timer(fire: boundary, interval: 0, repeats: false) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.isForeground else { return }
                self.refreshSuggestion()
            }
        }
        suggestionTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }
    // Greeting and recommendation boundaries differ. Refresh either at its actual local hour.
    private func nextHomeChange(after date: Date) -> Date? {
        let calendar = Calendar.current
        let greeting = [5, 11, 14, 18, 23].compactMap {
            calendar.nextDate(after: date, matching: DateComponents(hour: $0, minute: 0, second: 0),
                              matchingPolicy: .nextTime)
        }.min()
        return [greeting, PracticeSchedule.nextBoundary(after: date)].compactMap { $0 }.min()
    }

    enum Feedback { case selection, open, returnTouch, save, close }
    @ObservationIgnored private let tap = UISelectionFeedbackGenerator()
    @ObservationIgnored private let soft = UIImpactFeedbackGenerator(style: .soft)
    @ObservationIgnored private let light = UIImpactFeedbackGenerator(style: .light)

    func haptic() { feedback(.open) }

    func feedback(_ event: Feedback) {
        guard preferences.hapticsEnabled, UIApplication.shared.applicationState == .active else { return }
        switch event {
        case .selection: tap.selectionChanged()
        case .open: soft.impactOccurred(intensity: 0.54)
        case .returnTouch: soft.impactOccurred(intensity: 0.72)
        case .save: light.impactOccurred(intensity: 0.65)
        case .close: soft.impactOccurred(intensity: 0.32)
        }
    }
}
