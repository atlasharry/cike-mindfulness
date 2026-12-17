import SwiftUI
import UIKit

/// A drag starting on the form belongs to the form on both axes. A gesture
/// starting in the text or margin still belongs to the surrounding scroll view.
struct ContactSurface: UIViewRepresentable {
    let circular: Bool
    let track: (CGPoint, Bool) -> Void
    let finish: (Bool) -> Void

    func makeUIView(context: Context) -> Surface { Surface() }
    func updateUIView(_ view: Surface, context: Context) {
        view.circular = circular
        view.track = track
        view.finish = finish
    }

    final class Surface: UIView {
        var circular = false
        var track: ((CGPoint, Bool) -> Void)?
        var finish: ((Bool) -> Void)?

        override init(frame: CGRect) {
            super.init(frame: frame)
            isMultipleTouchEnabled = false
            let hold = UILongPressGestureRecognizer(target: self, action: #selector(reserve))
            hold.cancelsTouchesInView = false
            hold.delaysTouchesEnded = false
            hold.minimumPressDuration = 0
            hold.allowableMovement = .greatestFiniteMagnitude
            addGestureRecognizer(hold)
        }

        required init?(coder: NSCoder) { fatalError("Use init(frame:)") }
        @objc private func reserve(_ recognizer: UILongPressGestureRecognizer) {
            // Raw touches carry the points. Recognition only arbitrates a scroll.
        }

        override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
            if !circular {
                let side = min(bounds.width, bounds.height)
                return abs(point.x - bounds.midX) <= side * 0.49 && abs(point.y - bounds.midY) <= side * 0.49
            }
            return hypot(point.x - bounds.midX, point.y - bounds.midY) < min(bounds.width, bounds.height) * 0.48
        }

        private func move(_ touches: Set<UITouch>, began: Bool = false) {
            guard let point = touches.first?.location(in: self), bounds.width > 0 else { return }
            track?(point, began)
        }
        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { move(touches, began: true) }
        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { move(touches) }
        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
            move(touches)
            finish?(false)
        }
        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { finish?(true) }
    }
}
