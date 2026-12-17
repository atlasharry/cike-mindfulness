import CoreHaptics
import UIKit

/// Short, finite envelopes only. Stopping a finger never leaves a continuous
/// motor running. The breath rhythm is a separate, explicitly enabled effect.
@MainActor
final class SurfaceHaptics: NSObject {
    struct Feel {
        let spacing: Double
        let strength: Float
        let sharpness: Float
        let decay: TimeInterval

        init(_ scene: ReliefFrame.Scene) {
            switch scene {
            case .hands, .breath, .reeds:
                (spacing, strength, sharpness, decay) = (21, 0.26, 0.10, 0.126)
            case .feet:
                (spacing, strength, sharpness, decay) = (35, 0.36, 0.035, 0.147)
            case .sound, .stillWater, .rain, .tide:
                (spacing, strength, sharpness, decay) = (27, 0.31, 0.21, 0.115)
            case .sight, .emotion:
                (spacing, strength, sharpness, decay) = (24, 0.27, 0.13, 0.139)
            }
        }
    }

    private let soft = UIImpactFeedbackGenerator(style: .soft)
    private var engine: CHHapticEngine?
    private var player: (any CHHapticPatternPlayer)?
    private var ready = false
    private var startRequest: UUID?
    private var feel = Feel(.hands)
    private var gain: Float = 1
    private var beganAt: TimeInterval?
    private var travel = StrokeTravel()
    private var settled = false
    private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }
    private var foreground: Bool { UIApplication.shared.applicationState == .active }

    override init() {
        super.init()
        NotificationCenter.default.addObserver(self, selector: #selector(stop),
            name: UIApplication.willResignActiveNotification, object: nil)
    }

    deinit { NotificationCenter.default.removeObserver(self) }

    static func preview(_ strength: TouchStrength) {
        guard UIApplication.shared.applicationState == .active else { return }
        let pulse = UIImpactFeedbackGenerator(style: .soft)
        pulse.impactOccurred(intensity: CGFloat(0.48 * strength.gain))
    }

    func begin(_ point: CGPoint, scene: ReliefFrame.Scene, strength: TouchStrength, motion: Bool) {
        guard foreground else { return }
        silencePlayer()
        feel = Feel(scene)
        gain = strength.gain
        soft.impactOccurred(intensity: CGFloat((0.29 + 0.54 * feel.strength) * gain))
        guard motion else { return }
        let time = now
        beganAt = time
        settled = false
        travel.begin(at: point, time: time)
        warm()
    }

    func glide(_ point: CGPoint) {
        guard beganAt != nil, foreground else { return }
        guard let speed = travel.accent(at: point, time: now, stride: feel.spacing) else { return }
        let amount = Float(0.72 + 0.43 * speed)
        play(strength: feel.strength * amount, sharpness: feel.sharpness + 0.09 * Float(speed),
             duration: feel.decay * (1 - 0.20 * speed), peak: 0.30)
    }

    func rest() {
        guard let beganAt, foreground, !settled, !travel.moved, now - beganAt >= 0.25 else { return }
        settled = true
        travel.markRest(at: now)
        play(strength: feel.strength * 0.83, sharpness: 0.035, duration: 0.19, peak: 0.44)
    }

    func lift() {
        guard let start = beganAt else { return }
        beganAt = nil
        let time = now
        guard foreground, time - start > 0.26, travel.permitsLift(at: time) else { return }
        play(strength: feel.strength * 1.08, sharpness: 0.06, duration: 0.215, peak: 0.19)
    }

    func cancelContact() {
        beganAt = nil
        silencePlayer()
    }

    @objc func stop() {
        cancelContact()
        let old = engine
        startRequest = nil
        ready = false
        engine = nil
        old?.stoppedHandler = { _ in }
        old?.resetHandler = { }
        old?.stop(completionHandler: nil)
    }

    private func silencePlayer() {
        try? player?.stop(atTime: CHHapticTimeImmediate)
        player = nil
    }

    private func warm() {
        guard startRequest == nil, !ready, CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            let created = try CHHapticEngine()
            created.playsHapticsOnly = true
            created.isMutedForAudio = true
            created.isAutoShutdownEnabled = true
            created.stoppedHandler = { [weak self, weak created] _ in
                Task { @MainActor [weak self, weak created] in
                    guard let self, let created, self.engine === created else { return }
                    self.stop()
                }
            }
            created.resetHandler = { [weak self, weak created] in
                Task { @MainActor [weak self, weak created] in
                    guard let self, let created, self.engine === created else { return }
                    self.stop()
                }
            }
            engine = created
            let request = UUID()
            startRequest = request
            created.start(completionHandler: { [weak self] error in
                let failed = error != nil
                Task { @MainActor [weak self] in
                    guard let self, self.startRequest == request else { return }
                    self.startRequest = nil
                    if failed || !self.foreground { self.stop() }
                    else { self.ready = true }
                    // Only a future user gesture may play. Do not replay missed events.
                }
            })
        } catch { stop() }
    }

    private func play(strength: Float, sharpness: Float, duration: TimeInterval, peak: Double) {
        guard foreground else { return }
        let strength = min(1.0, strength * gain)
        guard ready, let engine else {
            soft.impactOccurred(intensity: CGFloat(strength) * 0.85)
            return
        }
        do {
            let event = CHHapticEvent(eventType: .hapticContinuous, parameters: [
                .init(parameterID: .hapticIntensity, value: strength),
                .init(parameterID: .hapticSharpness, value: sharpness)
            ], relativeTime: 0, duration: duration)
            let curve = CHHapticParameterCurve(parameterID: .hapticIntensityControl, controlPoints: [
                .init(relativeTime: 0, value: 0),
                .init(relativeTime: duration * peak, value: 1),
                .init(relativeTime: duration * 0.66, value: 0.42),
                .init(relativeTime: duration, value: 0)
            ], relativeTime: 0)
            let pattern = try CHHapticPattern(events: [event], parameterCurves: [curve])
            silencePlayer()
            let current = try engine.makePlayer(with: pattern)
            player = current
            try current.start(atTime: CHHapticTimeImmediate)
        } catch {
            stop()
            if foreground { soft.impactOccurred(intensity: CGFloat(strength) * 0.85) }
        }
    }
}
