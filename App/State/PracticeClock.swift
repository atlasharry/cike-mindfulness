import Foundation

/// Accumulates only foreground, unpaused time. The caller supplies monotonic uptime.
struct PracticeClock {
    let duration: TimeInterval
    private(set) var accumulated: TimeInterval = 0
    private(set) var startedAt: TimeInterval?
    var isRunning: Bool { startedAt != nil }

    mutating func resume(at uptime: TimeInterval) {
        guard startedAt == nil, accumulated < duration else { return }
        startedAt = uptime
    }

    mutating func pause(at uptime: TimeInterval) {
        accumulated = elapsed(at: uptime)
        startedAt = nil
    }

    func elapsed(at uptime: TimeInterval) -> TimeInterval {
        min(duration, max(0, accumulated + (startedAt.map { max(0, uptime - $0) } ?? 0)))
    }

    func isComplete(at uptime: TimeInterval) -> Bool { elapsed(at: uptime) >= duration }
}
