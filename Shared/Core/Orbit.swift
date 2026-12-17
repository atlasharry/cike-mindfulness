import Foundation
import simd

/// Camera-space rotations compose across separate drags. Only angular
/// velocity decays on release. The orientation has no restoring force.
struct Orbit: Equatable, Sendable {
    static let identity = SIMD4<Float>(0, 0, 0, 1)
    private var stored = identity
    private var lastPoint: CGPoint?
    private var lastTime = 0.0
    private var rate = SIMD2<Float>.zero
    private var releasedAt: Double?
    private var glide = SIMD2<Float>.zero

    private static func turning(_ angle: SIMD2<Float>, from base: SIMD4<Float>) -> SIMD4<Float> {
        let amount = simd_length(angle)
        guard amount.isFinite, amount > 0.000001 else { return base }
        let axis = SIMD3<Float>(angle.y / amount, angle.x / amount, 0)
        let q = simd_quatf(angle: amount, axis: axis) * simd_quatf(vector: base)
        return simd_normalize(q.vector)
    }

    init(_ previous: SIMD4<Float> = Self.identity) { stored = previous }

    func orientation(at time: Double) -> SIMD4<Float> {
        guard let releasedAt else { return stored }
        let progress = Float(1 - exp(-max(0, time - releasedAt) * 10))
        return Self.turning(glide * progress, from: stored)
    }

    var resting: SIMD4<Float> { Self.turning(glide, from: stored) }

    mutating func begin(_ point: CGPoint, at time: Double) {
        stored = orientation(at: time)
        releasedAt = nil
        glide = .zero
        rate = .zero
        lastPoint = point
        lastTime = time
    }

    mutating func move(_ point: CGPoint, at time: Double, diameter: CGFloat) {
        guard let lastPoint, diameter > 0, point != lastPoint else { return }
        let dx = Float((point.x - lastPoint.x) / diameter)
        let dy = Float((point.y - lastPoint.y) / diameter)
        guard dx.isFinite && dy.isFinite else { return }
        // One sweep from one edge of the visible form to the other can
        // turn it over. A second sweep continues through the back.
        let delta = SIMD2<Float>(dx, dy) * 4.6
        let elapsed = max(1.0 / 240, time - lastTime)
        let velocity = delta / Float(elapsed)
        rate += (velocity - rate) * Float(1 - exp(-elapsed * 27))
        stored = Self.turning(delta, from: stored)
        self.lastPoint = point
        lastTime = time
    }

    mutating func release(at time: Double, coasting: Bool) {
        guard lastPoint != nil else { return }
        lastPoint = nil
        let excess = max(0, time - lastTime - 0.016)
        let tail = rate * Float(0.078 * exp(-excess * 31))
        let speed = simd_length(tail)
        glide = coasting && speed > 0.012 ? tail * min(1, 0.255 / speed) : .zero
        releasedAt = time
    }
}
