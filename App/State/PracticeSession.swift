import Foundation
import Observation

/// One presented visit. Reading, sheets and scene changes do not advance it.
@MainActor @Observable
final class PracticeSession {
    let sessionID = UUID()
    let practice: Practice
    private(set) var openedAt: Date?
    var textVisible = true
    var motionAllowedByUser = true
    private(set) var isDismissed = false

    init(practice: Practice) { self.practice = practice }

    func didPresent(model: AppModel, at date: Date = .now) {
        guard !isDismissed, openedAt == nil else { return }
        openedAt = date
        model.recordOpened(sessionID: sessionID, practiceID: practice.id, at: date)
        model.haptic()
    }

    func dismiss() { isDismissed = true }
}
