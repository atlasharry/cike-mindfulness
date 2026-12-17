import MetalKit
import SwiftUI

/// A display is requested only when the local foreground clock or a touch
/// changes. MetalKit does not get a second independent display link.
struct ReliefSurface: UIViewRepresentable {
    let frame: ReliefFrame

    func makeUIView(context: Context) -> Drawing {
        Drawing(frame: frame)
    }

    func updateUIView(_ view: Drawing, context: Context) {
        view.present(frame)
    }

    static func dismantleUIView(_ view: Drawing, coordinator: ()) {
        view.releaseDrawables()
    }

    @MainActor final class Drawing: MTKView {
        private static let gpu = MTLCreateSystemDefaultDevice()
        private static let studio: ReliefRenderer.Studio? = {
            guard let device = gpu, let library = device.makeDefaultLibrary() else { return nil }
            return ReliefRenderer.Studio(device: device, library: library)
        }()
        private var artist: ReliefRenderer?
        private var picture: ReliefFrame
        private var substitute: UIImageView?
        private let inFlight = DispatchSemaphore(value: 3)

        init(frame: ReliefFrame) {
            self.picture = frame
            super.init(frame: .zero, device: Self.gpu)
            isOpaque = false
            layer.isOpaque = false
            backgroundColor = .clear
            clearColor = MTLClearColorMake(0, 0, 0, 0)
            (layer as? CAMetalLayer)?.colorspace = CGColorSpace(name: CGColorSpace.sRGB)
            colorPixelFormat = .bgra8Unorm
            framebufferOnly = true
            isUserInteractionEnabled = false
            accessibilityElementsHidden = true
            isPaused = true
            enableSetNeedsDisplay = true
            autoResizeDrawable = false
            artist = Self.studio.flatMap(ReliefRenderer.init(studio:))
            if artist == nil { displayStill() }
        }

        required init(coder: NSCoder) { fatalError("Use init(frame:)") }

        override func layoutSubviews() {
            super.layoutSubviews()
            substitute?.frame = bounds
            guard window != nil, bounds.width > 0, bounds.height > 0 else { return }
            let scale = min(traitCollection.displayScale, 1120 / max(bounds.width, bounds.height))
            let pixels = CGSize(width: max(1, (bounds.width * scale).rounded()),
                                height: max(1, (bounds.height * scale).rounded()))
            if drawableSize != pixels {
                drawableSize = pixels
                setNeedsDisplay()
            }
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window == nil {
                releaseDrawables()
            } else {
                setNeedsLayout()
                setNeedsDisplay()
            }
        }

        func present(_ next: ReliefFrame) {
            let appearanceChanged = picture.night != next.night || picture.scene != next.scene
            guard picture != next else { return }
            picture = next
            if artist != nil { setNeedsDisplay() }
            else if appearanceChanged { displayStill() }
        }

        private func displayStill() {
            let fallback = substitute ?? UIImageView(frame: bounds)
            fallback.contentMode = .scaleAspectFit
            fallback.image = UIImage(named: picture.scene.imageName(night: picture.night))
            if substitute == nil { addSubview(fallback); substitute = fallback }
        }

        override func draw(_ rect: CGRect) {
            guard window != nil, let artist, !bounds.isEmpty else { return }
            guard inFlight.wait(timeout: .now()) == .success else {
                setNeedsDisplay()
                return
            }
            guard let drawable = currentDrawable,
                  let command = artist.encode(picture, into: drawable.texture) else {
                inFlight.signal()
                displayStill()
                return
            }
            command.addCompletedHandler { [inFlight] _ in inFlight.signal() }
            command.present(drawable)
            command.commit()
            if let substitute { substitute.removeFromSuperview(); self.substitute = nil }
        }
    }
}

/// Carries the last angle for a family between Home and a practice. It is
/// private to this app session and does not become part of the journal.
final class ModelPoses {
    private var values = [ReliefFrame.Scene: SIMD4<Float>]()
    subscript(_ scene: ReliefFrame.Scene) -> SIMD4<Float> {
        get { values[scene] ?? Orbit.identity }
        set { values[scene] = newValue }
    }
}

extension EnvironmentValues {
    @Entry var modelPoses: ModelPoses? = nil
}
