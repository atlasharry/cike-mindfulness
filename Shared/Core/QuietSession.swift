import Foundation

/// A sit has its own pause and bell behavior, but shares the same foreground
/// clock and time illustration as a guided practice.
public struct QuietSession: Sendable {
    public enum Phase: Equatable, Sendable { case ready, sitting, paused, rested }
    public private(set) var phase = Phase.ready
    private(set) var clock: PracticeTime
    public var duration: TimeInterval? { clock.duration }

    public init(minutes: Int) {
        clock = PracticeTime(seconds: Double(minutes) * 60)
    }

    init(length: PracticeLength) {
        clock = PracticeTime(length)
    }

    public func remaining(at time: TimeInterval) -> TimeInterval? {
        clock.remaining(at: time)
    }

    public mutating func start(at time: TimeInterval) {
        guard time.isFinite, phase == .ready || phase == .paused else { return }
        clock.setRunning(true, at: time)
        phase = .sitting
    }

    public mutating func pause(at time: TimeInterval) {
        guard time.isFinite, phase == .sitting, !finishIfDue(at: time) else { return }
        clock.setRunning(false, at: time)
        phase = .paused
    }

    /// Interruptions and repeated checks cannot repeat the bell.
    @discardableResult public mutating func finishIfDue(at time: TimeInterval) -> Bool {
        guard phase == .sitting, clock.settleIfDue(at: time) else { return false }
        phase = .rested
        return true
    }
}
