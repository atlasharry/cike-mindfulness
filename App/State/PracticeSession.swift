import Foundation
import Observation

/// One presented visit. Reading, sheets and scene changes do not advance it.
@MainActor @Observable
final class PracticeSession {
    let sessionID = UUID()
    let practice: Practice
    let openedAt = Date()
    var textVisible = true
    var motionAllowedByUser = true
    private(set) var isDismissed = false
    private var hasRecordedOpen = false

    init(practice: Practice) { self.practice = practice }

    func didPresent(model: AppModel) {
        guard !isDismissed, !hasRecordedOpen else { return }
        hasRecordedOpen = true
        model.recordOpened(sessionID: sessionID, practiceID: practice.id, at: openedAt)
        model.haptic()
    }

    func dismiss() { isDismissed = true }
}
