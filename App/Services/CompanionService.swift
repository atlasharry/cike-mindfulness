import ActivityKit
import Foundation
import Observation

/// A quiet, time-limited Live Activity. A manually pinned practice takes priority.
@MainActor @Observable final class CompanionService {
    private(set) var isActive = false
    private(set) var endsAt: Date?
    private(set) var invitation: String?
    private(set) var practiceID: String?
    var isQuickReturn: Bool { isActive && practiceID == "" }
    var sessionID: UUID? { currentActivity?.attributes.sessionID }
    private(set) var errorMessage: String?
    private(set) var isSupported: Bool

    @ObservationIgnored private var currentActivity: Activity<MindfulnessAttributes>?
    @ObservationIgnored private var stateTask: Task<Void, Never>?
    @ObservationIgnored private var contentTask: Task<Void, Never>?
    @ObservationIgnored private var verificationTask: Task<Void, Never>?
    private var requestedContent: MindfulnessAttributes.ContentState?
    var isReplacing: Bool { requestedContent != nil }
    @ObservationIgnored private var expiryTask: Task<Void, Never>?
    @ObservationIgnored private var isPerformingOperation = false
    @ObservationIgnored private var operationWaiters: [CheckedContinuation<Void, Never>] = []

    init() {
        isSupported = ActivityAuthorizationInfo().areActivitiesEnabled
        // AppModel requests an entry after the app becomes active.
    }

    deinit {
        stateTask?.cancel()
        contentTask?.cancel()
        verificationTask?.cancel()
        expiryTask?.cancel()
    }

    func refresh() async {
        await beginOperation()
        defer { finishOperation() }
        guard !Task.isCancelled else { return }
        await reconcile()
    }

    func start(practice: Practice) async {
        await start(.init(invitation: practice.invitation, practiceID: practice.id))
    }

    func ensureReturn() async {
        await start(.quickReturn)
    }

    private func start(_ entry: MindfulnessAttributes.ContentState) async {
        await beginOperation()
        defer { finishOperation() }
        guard !Task.isCancelled else { return }
        errorMessage = nil
        await reconcile()
        // Tapping again does not restart or extend the existing eight-hour session.
        guard !isActive else { return }
        guard isSupported else {
            errorMessage = "实时活动暂不可用。可在系统设置中查看此刻正念的实时活动权限。"
            return
        }
        let start = Date()
        let end = CompanionSessionPolicy.endDate(startingAt: start)
        let attributes = MindfulnessAttributes(sessionID: UUID(), startedAt: start, endsAt: end)
        let content = ActivityContent(
            state: entry,
            staleDate: end
        )
        do {
            let activity = try Activity.request(attributes: attributes, content: content, pushType: nil)
            observe(activity)
        } catch {
            clearActivity()
            isSupported = ActivityAuthorizationInfo().areActivitiesEnabled
            errorMessage = "这次未能开启陪伴。请保持应用在前台，稍后再试。"
        }
    }

    /// Only change the activity the reader explicitly chose. If it ended while
    /// the confirmation was open, never start or overwrite another activity.
    func replaceInvitation(with practice: Practice, in session: UUID) async {
        await beginOperation()
        defer { finishOperation() }
        guard !Task.isCancelled else { return }
        errorMessage = nil
        await reconcile()
        guard !Task.isCancelled, let activity = currentActivity,
              activity.attributes.sessionID == session, activity.attributes.endsAt > Date() else {
            errorMessage = "刚才的陪伴已经结束或更换。请确认锁屏上当前的提示。"
            return
        }
        let replacement = MindfulnessAttributes.ContentState(invitation: practice.invitation, practiceID: practice.id)
        guard activity.content.state != replacement, !isReplacing else { return }
        requestedContent = replacement
        await activity.update(ActivityContent(state: replacement, staleDate: activity.attributes.endsAt))
        // update() can return before the new content is observable. The stream
        // is authoritative. Recheck only if delivery never reaches the app.
        guard sessionID == session, requestedContent == replacement else { return }
        verificationTask = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(5)) } catch { return }
            await self?.refresh()
            guard !Task.isCancelled, let self, self.sessionID == session,
                  self.requestedContent == replacement else { return }
            self.requestedContent = nil
            self.errorMessage = "还没有收到新的锁屏提示，请稍后再试。"
        }
    }

    func end() async {
        await beginOperation()
        defer { finishOperation() }
        guard !Task.isCancelled else { return }
        errorMessage = nil
        // Include recovered activities even if the app was relaunched before refresh finished.
        for activity in Activity<MindfulnessAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        clearActivity()
    }

    // Main-actor async methods can interleave across ActivityKit awaits. Queue
    // requests rather than dropping a user's End while reconciliation is running.
    private func beginOperation() async {
        if !isPerformingOperation {
            isPerformingOperation = true
            return
        }
        await withCheckedContinuation { continuation in
            operationWaiters.append(continuation)
        }
    }

    private func finishOperation() {
        if operationWaiters.isEmpty {
            isPerformingOperation = false
        } else {
            operationWaiters.removeFirst().resume()
        }
    }

    private func reconcile() async {
        isSupported = ActivityAuthorizationInfo().areActivitiesEnabled
        let activities = Activity<MindfulnessAttributes>.activities
        let snapshots = activities.map {
            CompanionSessionSnapshot(id: $0.id, startedAt: $0.attributes.startedAt,
                                     endsAt: $0.attributes.endsAt, isLive: Self.isLive($0.activityState))
        }
        let retainedID = CompanionSessionPolicy.retainedSessionID(in: snapshots, at: Date())
        for activity in activities where activity.id != retainedID {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        if let retained = activities.first(where: { $0.id == retainedID }),
           retained.attributes.endsAt > Date(), Self.isLive(retained.activityState) {
            if currentActivity?.id != retained.id { observe(retained) }
            else {
                isActive = true
                endsAt = retained.attributes.endsAt
                receive(retained.content.state)
            }
        } else {
            clearActivity()
        }
    }

    private static func isLive(_ state: ActivityState) -> Bool {
        switch state {
        case .active, .stale: true
        default: false
        }
    }

    private func observe(_ activity: Activity<MindfulnessAttributes>) {
        stateTask?.cancel()
        contentTask?.cancel()
        verificationTask?.cancel()
        requestedContent = nil
        expiryTask?.cancel()
        currentActivity = activity
        isActive = true
        endsAt = activity.attributes.endsAt
        receive(activity.content.state)
        contentTask = Task { [weak self] in
            for await content in activity.contentUpdates {
                guard !Task.isCancelled, let self, self.currentActivity?.id == activity.id else { return }
                self.receive(content.state)
            }
        }
        stateTask = Task { [weak self] in
            for await state in activity.activityStateUpdates {
                guard !Task.isCancelled, let self, self.currentActivity?.id == activity.id else { return }
                if !Self.isLive(state) {
                    self.clearActivity()
                    return
                }
            }
        }
        let remaining = max(0, activity.attributes.endsAt.timeIntervalSinceNow)
        expiryTask = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(remaining)) }
            catch { return }
            guard !Task.isCancelled else { return }
            // Background suspension may defer this; foreground refresh also enforces expiry.
            await self?.refresh()
        }
    }

    private func receive(_ state: MindfulnessAttributes.ContentState) {
        if invitation != state.invitation || practiceID != state.practiceID { errorMessage = nil }
        invitation = state.invitation
        practiceID = state.practiceID
        if requestedContent == state {
            requestedContent = nil
            verificationTask?.cancel()
            verificationTask = nil
        }
    }

    private func clearActivity() {
        stateTask?.cancel()
        contentTask?.cancel()
        verificationTask?.cancel()
        requestedContent = nil
        expiryTask?.cancel()
        stateTask = nil
        contentTask = nil
        verificationTask = nil
        expiryTask = nil
        currentActivity = nil
        isActive = false
        endsAt = nil
        invitation = nil
        practiceID = nil
    }
}
