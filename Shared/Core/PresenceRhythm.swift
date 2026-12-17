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
        fileprivate let timeSinceReversal: TimeInterval

        public func beginsHapticPhase(after previousHalfCycle: Int) -> Bool {
            // Allow ordinary frame jitter, but never start a full haptic late in a phase.
            halfCycle > 0 && previousHalfCycle == halfCycle - 1 && timeSinceReversal <= 0.15
        }
    }

    public static func breath(at elapsed: TimeInterval) -> BreathSample {
        let time = elapsed.isFinite ? max(0, elapsed) : 0
        let withinCycle = time.truncatingRemainder(dividingBy: breathPeriod)
        let angle = withinCycle / breathPeriod * 2 * Double.pi
        let half = breathPeriod / 2
        return BreathSample(
            openingAmount: (1 - cos(angle)) / 2,
            isOpening: withinCycle < half,
            halfCycle: Int(min(floor(time / half), Double(Int.max / 2))),
            timeSinceReversal: withinCycle.truncatingRemainder(dividingBy: half)
        )
    }
}

/// Petals travel at slightly different speeds but arrive together at the
/// visual and tactile reversal. The eased offset vanishes at both ends.
extension PresenceRhythm.BreathSample {
    func petalAmount(slot: Int, inner: Bool) -> Double {
        let offset = sin(Double(slot) * .pi / 4 + (inner ? 1.9 : 0))
        return openingAmount + 0.28 * offset * openingAmount * (1 - openingAmount)
    }
}
