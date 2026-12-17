import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// The surface glides after the finger, but the contact light responds at once.
/// Sampling depends only on foreground seconds and never on the display rate.
struct SurfaceContact {
    struct Sample {
        let position: CGPoint
        let pressure: Double
        let drag: CGPoint
        let speed: Double
        let light: Double
    }

    private(set) var touching = false
    private var initial = CGPoint.zero
    private var target = CGPoint.zero
    private var previous = CGPoint.zero
    private var initialLoad = 0.0
    private var changedAt = 0.0
    private var movedAt = 0.0
    private var velocity = 0.0
    private var initialPull = CGPoint.zero
    private(set) var ripple: CGPoint = .zero
    private var releasedAt = -10.0
    private(set) var energy = 0.0

    func age(at time: Double) -> Double { min(2.5, max(0, time - releasedAt)) }

    func sample(at time: Double) -> Sample {
        let age = max(0, time - changedAt)
        let sinceMove = max(0, time - movedAt)
        let lag = exp(-sinceMove / 0.065)
        let spot = CGPoint(x: target.x + (previous.x - target.x) * lag,
                           y: target.y + (previous.y - target.y) * lag)
        let pressure: Double
        if touching {
            pressure = 1 - (1 - initialLoad) * exp(-age * 8.6)
        } else {
            // Critically damped return: the bend settles before the wake does.
            let k = age * 6.2
            pressure = initialLoad * (1 + k) * exp(-k)
        }
        let distance = CGPoint(x: spot.x - initial.x, y: spot.y - initial.y)
        let pull = CGPoint(x: 69 * tanh(distance.x / 90) + initialPull.x * (touching ? exp(-age * 9.0) : 1),
                           y: 60 * tanh(distance.y / 78) + initialPull.y * (touching ? exp(-age * 9.0) : 1))
        return Sample(position: spot, pressure: pressure, drag: pull,
                      speed: velocity * exp(-sinceMove * 9),
                      light: touching ? min(1, 0.42 + pressure) : initialLoad * exp(-age * 4.0))
    }

    mutating func begin(_ point: CGPoint, at time: Double) {
        let old = sample(at: time)
        previous = old.pressure > 0.1 ? old.position : point
        initial = previous
        initialPull = old.pressure > 0.1 ? old.drag : .zero
        initialLoad = max(0.055, old.pressure)
        target = point
        touching = true
        velocity = 0
        changedAt = time
        movedAt = time
    }

    mutating func move(_ point: CGPoint, at time: Double) {
        guard touching, point != target else { return }
        let old = sample(at: time)
        let dt = max(1.0/240, time - movedAt)
        let speed = min(1, hypot(point.x - target.x, point.y - target.y) / dt / 365)
        velocity += (speed - velocity) * (1 - exp(-dt * 17))
        previous = old.position
        target = point
        movedAt = time
    }

    mutating func lift(at time: Double, cancelled: Bool) {
        guard touching else { return }
        let old = sample(at: time)
        initialLoad = old.pressure
        initialPull = old.drag
        initial = old.position
        previous = old.position
        movedAt = time
        changedAt = time
        touching = false
        if !cancelled { pulse(at: target, time: time, energy: 0.72 + 0.18 * old.pressure + 0.23 * old.speed) }
    }

    mutating func pulse(at point: CGPoint, time: Double, energy: Double) {
        ripple = point
        self.energy = energy
        releasedAt = time
    }
}

/// Distance produces individual tactile accents. Tiny jitter and a finger
/// at rest are silent. Fast strokes merge instead of queuing stale pulses.
struct StrokeTravel {
    private var last: CGPoint?
    private var lastAccent = CGPoint.zero
    private var stamp = 0.0
    private var lastPulse = 0.0
    private var travel = 0.0
    private var speed = 0.0
    private(set) var moved = false

    mutating func begin(at p: CGPoint, time: Double) {
        self = StrokeTravel()
        last = p
        lastAccent = p
        stamp = time
        lastPulse = time
    }

    mutating func accent(at p: CGPoint, time: Double, stride: Double) -> Double? {
        guard let last, time > stamp, time.isFinite else { return nil }
        let d = hypot(p.x - last.x, p.y - last.y)
        guard d >= 1.1 else { return nil }
        let elapsed = time - stamp
        speed += (min(1.0, d / elapsed / 340) - speed) * (1 - exp(-elapsed * 13))
        self.last = p
        stamp = time
        travel += min(28, d)
        if travel > 7 { moved = true }
        guard travel >= stride, time - lastPulse >= 0.13,
              hypot(p.x - lastAccent.x, p.y - lastAccent.y) >= min(11, stride * 0.51) else { return nil }
        lastAccent = p
        lastPulse = time
        travel = 0
        return speed
    }

    mutating func markRest(at time: Double) {
        lastPulse = time
        lastAccent = last ?? .zero
        travel = 0
    }

    func permitsLift(at time: Double) -> Bool {
        time - lastPulse >= 0.11
    }
}
