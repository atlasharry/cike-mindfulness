import Foundation

// A recording boundary for this scoped executable, not a replacement session.
// The production AppModel uses the same LocalStore.append UUID deduplication.
@MainActor final class AppModel {
    let store: LocalStore
    private(set) var entryHapticCalls = 0
    func haptic() { entryHapticCalls += 1 }
    init(store: LocalStore) { self.store = store }
    func recordOpened(sessionID: UUID, practiceID: String, at date: Date) {
        store.append(.opened(id: sessionID, practiceID: practiceID, at: date))
    }
}

@main struct UntimedSessionChecks {
    @MainActor static func main() throws {
        let suite = "UntimedSessionChecks.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let model = AppModel(store: LocalStore(defaults: defaults))
        let practice = PracticeCatalog.fallback.practices[0]
        let before = Date()
        let session = PracticeSession(practice: practice)
        let identity = session.sessionID
        let openedAt = session.openedAt
        assert(openedAt >= before && openedAt <= Date())
        assert(session.textVisible && session.motionAllowedByUser)
        assert(model.store.records.isEmpty, "Creation/route preparation must not count as presentation")
        assert(model.entryHapticCalls == 0)

        session.didPresent(model: model)
        session.didPresent(model: model) // repeated view appearance
        session.textVisible = false
        session.motionAllowedByUser = false
        session.didPresent(model: model) // guidance sheet/foreground return
        assert(model.store.records.count == 1)
        assert(model.entryHapticCalls == 1, "Only first actual presentation can request entry feedback")
        assert(model.store.records[0].id == identity)
        assert(model.store.records[0].date == openedAt)
        assert(model.store.records[0].kind == .opened)
        assert(model.store.records[0].durationSeconds == nil)
        assert(model.store.records[0].completed == nil)
        assert(session.practice.anchorText == practice.anchorText)
        assert(session.practice.supportText == practice.supportText)
        assert(!session.textVisible && !session.motionAllowedByUser)

        session.dismiss()
        session.dismiss()
        session.didPresent(model: model)
        assert(session.isDismissed)
        assert(model.store.records.count == 1)
        assert(model.entryHapticCalls == 1, "Only first actual presentation can request entry feedback")
        assert(session.sessionID == identity && session.openedAt == openedAt)

        let nextVisit = PracticeSession(practice: practice)
        assert(nextVisit.sessionID != identity)
        assert(nextVisit.textVisible && nextVisit.motionAllowedByUser)
        nextVisit.didPresent(model: model)
        assert(model.store.records.count == 2, "A fresh presentation is a new visit")
        assert(model.entryHapticCalls == 2)

        let neverPresented = PracticeSession(practice: practice)
        neverPresented.dismiss()
        neverPresented.didPresent(model: model)
        assert(model.store.records.count == 2)
        assert(model.entryHapticCalls == 2, "Dismissal without presentation must request no feedback")

        model.store.preferences.favoriteIDs = [practice.id]
        model.store.clearHistory()
        nextVisit.didPresent(model: model)
        assert(model.store.records.isEmpty, "A live view must not recreate history after explicit deletion")
        assert(model.entryHapticCalls == 2)
        assert(model.store.preferences.favoriteIDs == [practice.id])

        let prohibited = Set(["clock", "timer", "elapsed", "paused", "finished", "saved", "backgroundPause", "stepIndex", "isInterrupted"])
        let storedNames = Set(Mirror(reflecting: session).children.compactMap(\.label).map { $0.replacingOccurrences(of: "_", with: "") })
        assert(storedNames.isDisjoint(with: prohibited), "Session must have no timed/completion/interruption state")
        print("PASS: actual PracticeSession fixed identity, once-only presented visit, immediate idempotent dismiss, independent visit controls, no timed/completion/interruption state")
    }
}
