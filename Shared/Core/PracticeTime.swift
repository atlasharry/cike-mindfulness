import Foundation

enum PracticeLength: Int, Codable, CaseIterable, Sendable, Identifiable {
    case half = 30, minute = 60, two = 120, three = 180, five = 300, ten = 600, fifteen = 900, twenty = 1200, thirty = 1800, free = 0
    var id: Int { rawValue }
    var title: String {
        switch self {
        case .free: "不限时"
        case .half: "半分钟"
        default: "\(rawValue / 60) 分钟"
        }
    }
}

enum TimePicture: String, Codable, CaseIterable, Sendable {
    case petals, current
    var title: String { self == .petals ? "落花" : "流水" }
    var symbol: String { self == .petals ? "camera.macro" : "water.waves" }
    var detail: String {
        self == .petals ? "六片花瓣依次落入水中。最后一片落下，就可以收尾了。" :
            "一叶随水流向右岸。漂到岸边，水面就会慢慢静下来。"
    }
}

/// One visit, one source of elapsed foreground time. Pausing the display
/// motion never changes the duration. The clock never writes to history.
struct PracticeTime: Equatable, Sendable {
    let duration: TimeInterval?
    private(set) var finished = false
    private var accrued: TimeInterval = 0
    private var began: TimeInterval?
    var running: Bool { began != nil }
    var isTimed: Bool { duration != nil }

    init(_ length: PracticeLength) {
        self.init(seconds: TimeInterval(length.rawValue))
    }

    init(seconds: TimeInterval) {
        duration = seconds.isFinite && seconds > 0 ? seconds : nil
    }

    mutating func setRunning(_ active: Bool, at time: TimeInterval) {
        guard !finished, time.isFinite, active != running else { return }
        if active {
            began = time
        } else {
            accrued = elapsed(at: time)
            began = nil
        }
    }

    func elapsed(at time: TimeInterval) -> TimeInterval {
        accrued + (began.map { max(0, time - $0) } ?? 0)
    }

    func remaining(at time: TimeInterval) -> TimeInterval? {
        duration.map { max(0, $0 - elapsed(at: time)) }
    }

    func fraction(at time: TimeInterval) -> Double {
        guard let duration else { return 0 }
        return min(1, elapsed(at: time) / duration)
    }

    @discardableResult mutating func settleIfDue(at time: TimeInterval) -> Bool {
        guard let duration, time.isFinite, !finished, remaining(at: time) == 0 else { return false }
        accrued = duration
        began = nil
        finished = true
        return true
    }
}
