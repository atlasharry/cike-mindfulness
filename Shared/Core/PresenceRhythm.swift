import Foundation

/// The displayed breath artwork and optional phase feedback share this one cycle.
/// This is animation timing, not a duration, completion rule, or prescribed breathing task.
public enum PresenceRhythm {
    public static let breathPeriod: TimeInterval = 8
    public static let wakeDuration: TimeInterval = 0.55

    public struct BreathSample: Equatable, Sendable {
        public let openingAmount: Double
        public let isOpening: Bool
        public let halfCycle: Int
    }

    public static func breath(at elapsed: TimeInterval) -> BreathSample {
        let time = elapsed.isFinite ? max(0, elapsed) : 0
        let withinCycle = time.truncatingRemainder(dividingBy: breathPeriod)
        let angle = withinCycle / breathPeriod * 2 * Double.pi
        let half = breathPeriod / 2
        return BreathSample(
            openingAmount: (1 - cos(angle)) / 2,
            isOpening: withinCycle < half,
            halfCycle: Int(min(floor(time / half), Double(Int.max / 2)))
        )
    }
}
