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

    init(catalog: PracticeCatalog, store: LocalStore, companion: CompanionService) {
        self.catalog = catalog
        self.store = store
        self.companion = companion
        preferences = store.preferences
        records = Array(store.records.reversed())
        presentation = PresentationCoordinator(initial: store.preferences.hasCompletedOnboarding ? nil : .onboarding)
    }

    var suggestion: Practice { catalog.suggested(at: now) }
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
    func save(_ practice: Practice, elapsed: Int, completed: Bool) {
        guard elapsed > 0 else { return }
        store.append(PracticeRecord(id: UUID(), practiceID: practice.id, date: Date(), durationSeconds: elapsed, completed: completed))
        records = Array(store.records.reversed())
    }
    func clearHistory() { store.clearHistory(); records = Array(store.records.reversed()) }
    func reset() {
        store.reset()
        preferences = store.preferences
        records = Array(store.records.reversed())
        selectedTab = 0
        presentation.present(.onboarding)
        Task { await companion.end() }
    }
    func handle(url: URL) {
        guard let route = AppRoute(url: url) else { return }
        preferences.hasCompletedOnboarding = true
        if let ready = presentation.request(route) { apply(ready) }
    }
    private func apply(_ route: AppRoute) {
        switch route {
        case .practice(let id):
            if catalog.routablePractice(id: id) != nil { presentation.present(.practice(id)) }
            else { routeMessage = "这个练习暂时找不到，请从练习页重新选择。"; selectedTab = 1 }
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

@MainActor @Observable
final class PracticeSession {
    let practice: Practice
    private var clock: PracticeClock
    private var timer: Task<Void, Never>?
    private(set) var elapsed: TimeInterval = 0
    private(set) var paused = false
    private(set) var finished = false
    private(set) var saved = false
    var backgroundPause = false
    var stepIndex: Int {
        var end = 0
        for (index, step) in practice.steps.enumerated() {
            end += step.durationSeconds
            if elapsed < Double(end) { return index }
        }
        return max(0, practice.steps.count - 1)
    }
    var stepText: String { practice.steps.isEmpty ? practice.invitation : practice.steps[stepIndex].text }
    init(practice: Practice) {
        self.practice = practice
        clock = PracticeClock(duration: Double(practice.durationSeconds))
    }
    func begin() {
        guard timer == nil, !finished else { return }
        clock.resume(at: ProcessInfo.processInfo.systemUptime)
        timer = Task { [weak self] in
            while !Task.isCancelled {
                do { try await Task.sleep(for: .milliseconds(200)) } catch { return }
                guard let self else { return }
                self.tick()
                if self.finished { return }
            }
        }
    }
    private func tick() {
        let uptime = ProcessInfo.processInfo.systemUptime
        elapsed = clock.elapsed(at: uptime)
        if clock.isComplete(at: uptime) {
            finished = true
            clock.pause(at: uptime)
        }
    }
    func pause(background: Bool = false) {
        guard !finished else { return }
        clock.pause(at: ProcessInfo.processInfo.systemUptime)
        elapsed = clock.accumulated
        paused = true
        backgroundPause = background
    }
    func resume() {
        guard !finished else { return }
        backgroundPause = false
        paused = false
        clock.resume(at: ProcessInfo.processInfo.systemUptime)
    }
    func stop(model: AppModel) {
        clock.pause(at: ProcessInfo.processInfo.systemUptime)
        elapsed = clock.accumulated
        if elapsed >= Double(practice.durationSeconds) { finished = true }
        timer?.cancel()
        timer = nil
        guard !saved else { return }
        saved = true
        model.save(practice, elapsed: Int(elapsed), completed: finished)
    }
}
