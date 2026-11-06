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
    var activePractice: Practice?
    var sheet: AppSheet?
    var routeMessage: String?
    var now = Date()

    init(catalog: PracticeCatalog, store: LocalStore, companion: CompanionService) {
        self.catalog = catalog
        self.store = store
        self.companion = companion
        preferences = store.preferences
        records = Array(store.records.reversed())
    }

    var suggestion: Practice { catalog.suggested(at: now) }
    var colorScheme: ColorScheme? {
        switch preferences.appearance { case .system: nil; case .light: .light; case .dark: .dark }
    }
    func finishOnboarding() { preferences.hasCompletedOnboarding = true }
    func toggleFavorite(_ id: String) {
        if preferences.favoriteIDs.contains(id) { preferences.favoriteIDs.remove(id) }
        else { preferences.favoriteIDs.insert(id) }
    }
    func start(_ practice: Practice) { activePractice = practice }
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
        Task { await companion.end() }
    }
    func handle(url: URL) {
        guard let route = AppRoute(url: url) else { return }
        finishOnboarding()
        switch route {
        case .practice(let id):
            if let practice = catalog.practice(id: id) { activePractice = practice }
            else { routeMessage = "这个练习暂时找不到，请从练习页重新选择。"; selectedTab = 1 }
        case .companion: sheet = .companion
        case .widgetGuide: sheet = .widgetGuide
        }
    }
    func becameActive() async { now = Date(); await companion.refresh() }
    func haptic() {
        guard preferences.hapticsEnabled else { return }
        UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.45)
    }
}

enum AppSheet: String, Identifiable {
    case companion, widgetGuide, evidence, privacy, history
    var id: String { rawValue }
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
