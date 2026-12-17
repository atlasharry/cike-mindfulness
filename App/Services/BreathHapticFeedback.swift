import CoreHaptics
import UIKit

/// Optional accents at visual phase boundaries. The caller owns family, preference,
/// motion and presentation gating, and must stop as soon as any gate closes.
/// Nothing is queued for a later phase or replayed after interruption/reset.
@MainActor
final class BreathHapticFeedback: NSObject {
    private var engine: CHHapticEngine?
    private var player: (any CHHapticPatternPlayer)?
    private var quietUntil: TimeInterval = 0

    override init() {
        super.init()
        NotificationCenter.default.addObserver(self, selector: #selector(leftForeground),
                                               name: UIApplication.willResignActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(leftForeground),
                                               name: UIApplication.didEnterBackgroundNotification, object: nil)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    func play(opening: Bool) {
        // A manual impact takes priority over a coincident reversal. Never
        // schedule a delayed catch-up that would fall out of sync with the bloom.
        guard ProcessInfo.processInfo.systemUptime >= quietUntil else { return }
        guard UIApplication.shared.applicationState == .active,
              CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            stop()
            return
        }
        do {
            let engine = try availableEngine()
            try player?.stop(atTime: CHHapticTimeImmediate)
            player = nil
            // Synchronous start has no delayed completion that could replay an old phase.
            try engine.start()
            guard UIApplication.shared.applicationState == .active else {
                stop()
                return
            }
            let nextPlayer = try engine.makePlayer(with: Self.pattern(opening: opening))
            player = nextPlayer
            try nextPlayer.start(atTime: CHHapticTimeImmediate)
        } catch {
            // Unsupported hardware, interruptions and engine errors simply omit feedback.
            stop()
        }
    }

    func yieldToTouch() {
        quietUntil = ProcessInfo.processInfo.systemUptime + 0.28
        try? player?.stop(atTime: CHHapticTimeImmediate)
        player = nil
    }

    func stop() {
        let previousEngine = engine
        engine = nil
        try? player?.stop(atTime: CHHapticTimeImmediate)
        player = nil
        previousEngine?.stoppedHandler = { _ in }
        previousEngine?.resetHandler = { }
        previousEngine?.stop(completionHandler: nil)
    }

    @objc private func leftForeground() {
        stop()
    }

    private func availableEngine() throws -> CHHapticEngine {
        if let engine { return engine }
        let created = try CHHapticEngine()
        created.playsHapticsOnly = true
        created.isMutedForAudio = true
        created.isAutoShutdownEnabled = true
        created.stoppedHandler = { [weak self, weak created] _ in
            DispatchQueue.main.async { [weak self, weak created] in
                guard let self, let created, self.engine === created else { return }
                self.stop()
            }
        }
        created.resetHandler = { [weak self, weak created] in
            DispatchQueue.main.async { [weak self, weak created] in
                guard let self, let created, self.engine === created else { return }
                // Recreate only at a future caller-driven phase, never catch up now.
                self.stop()
            }
        }
        engine = created
        return created
    }

    private static func pattern(opening: Bool) throws -> CHHapticPattern {
        let duration = 3.2
        let event = CHHapticEvent(eventType: .hapticContinuous, parameters: [
            CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.32),
            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.05)
        ], relativeTime: 0, duration: duration)
        // Both begin/end at zero to avoid an abrupt edge. Opening gradually rises;
        // closing has a brief soft entry and a longer fall. No audio events exist.
        let values: [(TimeInterval, Float)] = opening
            ? [(0, 0), (0.3, 0.12), (2.8, 0.6), (duration, Float(0))]
            : [(0, 0), (0.2, 0.6), (1.6, 0.3), (duration, Float(0))]
        let curve = CHHapticParameterCurve(parameterID: .hapticIntensityControl,
            controlPoints: values.map { CHHapticParameterCurve.ControlPoint(relativeTime: $0.0, value: $0.1) },
            relativeTime: 0)
        return try CHHapticPattern(events: [event], parameterCurves: [curve])
    }
}
