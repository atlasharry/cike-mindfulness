import Foundation

/// A movement anywhere on the sculpture is a rotation. A deliberate hold
/// still reveals the touch prompt. Only a stationary short tap toggles focus.
struct SurfaceGesture {
    enum Result: Equatable { case tap, pause, drag }
    static let dwell: TimeInterval = 0.36
    let origin: CGPoint
    private(set) var held = false
    private(set) var moved = false
    init(at point: CGPoint) { origin = point }
    mutating func beginPause() -> Bool {
        guard !moved, !held else { return false }
        held = true
        return true
    }
    mutating func move(to point: CGPoint) {
        if hypot(point.x - origin.x, point.y - origin.y) > 6 { moved = true }
    }
    var result: Result { moved ? .drag : held ? .pause : .tap }
}
