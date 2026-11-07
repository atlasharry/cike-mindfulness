import SwiftUI

enum FieldPresentation {
    case invitation, immersion, miniature
}

/// Original moving light. The timeline owns scene/visibility/accessibility gates.
/// The visible breath cycle may drive opt-in feedback; it never measures a practice.
struct PresenceField: View {
    let family: PracticeFamily
    var presentation: FieldPresentation = .invitation
    var animated = true
    var reaction = 0
    var onBreathPhase: ((Bool) -> Void)? = nil

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var responseOrigin: TimeInterval?
    @State private var wakeOrigin: TimeInterval?
    @State private var responseClock = MotionDriver()
    @State private var visible = false
    @Environment(\.scenePhase) private var scenePhase

    private var motionPermitted: Bool {
        animated && presentation != .miniature && !reduceMotion && scenePhase == .active
    }

    var body: some View {
        MotionTimeline(animated: animated && presentation != .miniature,
                       frameInterval: presentation == .immersion ? 1.0 / 60 : 1.0 / 30) { elapsed in
            let breath = PresenceRhythm.breath(at: elapsed)
            GeometryReader { geometry in
                let layout = FieldLayout(size: geometry.size, presentation: presentation, family: family)
                let phase = FieldPhase(time: elapsed, wake: wakeProgress)
                let response = responseAmount
                ZStack {
                    Rectangle()
                        .fill(.white)
                        .colorEffect(ShaderLibrary.presenceLight(
                            .float2(Float(geometry.size.width), Float(geometry.size.height)),
                            .float2(Float(layout.center.x), Float(layout.center.y)),
                            .float(Float(layout.scale)),
                            phase.shaderA, phase.shaderB,
                            .float(Float(family.fieldIndex)),
                            .float(scheme == .dark ? 1 : 0),
                            .float(presentation == .miniature ? 0.68 : 1),
                            .float(Float(response)), .float(Float(phase.wake))
                        ))
                    if family.hasMembranes {
                        Canvas { context, _ in
                            MembraneField(layout: layout, dark: scheme == .dark,
                                          phase: phase, response: response)
                                .draw(family: family, in: context)
                        }
                    }
                }
                .mask {
                    if presentation == .miniature {
                        Rectangle()
                    } else {
                        // Fixed to the composition, never animated: the invitation and
                        // support copy keep a stable quiet zone above the material.
                        LinearGradient(stops: [
                            .init(color: .clear, location: presentation == .invitation ? 0.28 : 0.20),
                            .init(color: .black, location: presentation == .invitation ? 0.50 : 0.39),
                            .init(color: .black, location: 1)
                        ], startPoint: .top, endPoint: .bottom)
                    }
                }
            }
            .onChange(of: breath.halfCycle) { previous, current in
                // This observes the sample actually supplied to this frame, outside
                // Canvas/Metal. No initial event and no skipped-boundary catch-up.
                guard family == .breath, visible, motionPermitted,
                      current > previous, current - previous == 1,
                      let wakeOrigin,
                      responseClock.time() - wakeOrigin >= PresenceRhythm.wakeDuration else { return }
                onBreathPhase?(breath.isOpening)
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
        .onAppear {
            visible = true
            responseClock.setRunning(motionPermitted)
            beginWake()
        }
        .onDisappear {
            visible = false
            responseClock.setRunning(false)
        }
        .onChange(of: motionPermitted) { _, allowed in
            responseClock.setRunning(visible && allowed)
            if allowed { beginWake() }
        }
        .onChange(of: family) { _, _ in
            beginWake()
        }
        .onChange(of: reaction) { _, _ in
            guard motionPermitted, visible else { return }
            responseOrigin = responseClock.time()
        }
    }

    private func beginWake() {
        guard visible, motionPermitted else { return }
        wakeOrigin = responseClock.time()
    }

    private var wakeProgress: Double {
        guard let wakeOrigin else { return 1 }
        return Self.smoothstep((responseClock.time() - wakeOrigin) / PresenceRhythm.wakeDuration)
    }

    private static func smoothstep(_ progress: Double) -> Double {
        let x = min(1, max(0, progress))
        return x * x * (3 - 2 * x)
    }

    /// One broad light response after a deliberate action; never a looping pulse.
    /// Its clock shares the same gates as the main timeline, including phase-preserving pause.
    private var responseAmount: Double {
        guard let origin = responseOrigin else { return 0 }
        let age = max(0, responseClock.time() - origin)
        guard age < 1 else { return 0 }
        let attack = 0.19
        let envelope = age < attack
            ? Self.smoothstep(age / attack)
            : 1 - Self.smoothstep((age - attack) / (1 - attack))
        return 0.56 * envelope
    }
}

private extension PracticeFamily {
    var hasMembranes: Bool { self == .hands || self == .feet || self == .breath }
    var fieldIndex: Int {
        switch self {
        case .hands: 0
        case .feet: 1
        case .breath: 2
        case .sound: 3
        case .sight: 4
        case .emotion: 5
        }
    }
}

/// Spatial scale follows the screen width, so the artwork is an environment rather than
/// a small icon fitted into the middle of a tall phone. Edges intentionally leave the view.
private struct FieldLayout {
    let size: CGSize
    let presentation: FieldPresentation
    let family: PracticeFamily
    var scale: Double {
        switch presentation {
        case .invitation: max(1, min(size.width * 1.16, size.height * 1.3))
        case .immersion: max(1, min(size.width * 1.25, size.height * 1.02))
        case .miniature: max(1, min(size.width, size.height) * 1.45)
        }
    }
    var center: CGPoint {
        switch presentation {
        case .invitation: CGPoint(x: size.width * 0.67, y: size.height * (family == .feet ? 0.62 : 0.76))
        case .immersion: CGPoint(x: size.width * 0.57, y: size.height * 0.69)
        case .miniature: CGPoint(x: size.width * 0.52, y: size.height * 0.58)
        }
    }
    func point(_ x: Double, _ y: Double) -> CGPoint {
        CGPoint(x: center.x + x * scale, y: center.y + y * scale)
    }
}

/// Reduce each oscillator in Double before conversion to Float. No ever-growing shader time,
/// float precision drift, frame counter, random seed, timer, or large-period discontinuity.
private struct FieldPhase {
    let values: [Double]
    let breath: PresenceRhythm.BreathSample
    let wake: Double
    init(time: TimeInterval, wake: Double) {
        let safe = time.isFinite ? max(0, time) : 0
        values = [8.0, 7.2, 6.4, 9.1, 7.6, 6.8, 8.8, 10.0]
            .map { safe.truncatingRemainder(dividingBy: $0) / $0 * 2 * .pi }
        breath = PresenceRhythm.breath(at: safe)
        self.wake = min(1, max(0, wake))
    }
    var shaderA: Shader.Argument { .float4(values[0], values[1], values[2], values[3]) }
    var shaderB: Shader.Argument { .float4(values[4], values[5], values[6], values[7]) }
    /// A secondary fold can trail the main face between turns. Its displacement
    /// and velocity vanish at both reversals, preserving the shared haptic timing.
    func foldingAmount(_ open: Double, oscillator: Int, lag: Double) -> Double {
        let envelope = 4 * open * (1 - open)
        return open - lag * envelope * sin(values[oscillator])
    }
    func wave(_ index: Int, offset: Double = 0) -> Double {
        sin(values[index % values.count] + offset)
    }
}

private struct Membrane {
    var x: Double
    var y: Double
    var length: Double
    var width: Double
    var angle: Double
    var tilt: Double
    var curl: Double
    var depth: Double
    var tint: Int
    var seed: Double
    var presence: Double = 1
    var edgeStrength: Double = 1
}

/// A bounded group of individually curved, projected membranes. The far lip, transmitted body,
/// folded near edge, contact shadow and grazing highlight are separate parts of one shell.
/// The shape is never an ellipse, radial repeat or a pointed/tapered ribbon.
private struct MembraneField {
    let layout: FieldLayout
    let dark: Bool
    let phase: FieldPhase
    let response: Double

    private var pearl: Color { Color(red: 0.91, green: 0.97, blue: 1) }
    private var ice: Color { Color(red: 0.68, green: 0.87, blue: 0.94) }
    private var blue: Color { Color(red: 0.20, green: 0.44, blue: 0.70) }
    private var deep: Color { Color(red: 0.10, green: 0.23, blue: 0.40) }
    private var aqua: Color { Color(red: 0.29, green: 0.68, blue: 0.73) }
    private var apricot: Color { Color(red: 0.92, green: 0.68, blue: 0.48) }

    func draw(family: PracticeFamily, in context: GraphicsContext) {
        guard layout.size.width > 0, layout.size.height > 0 else { return }
        let shells = membranes(family).sorted { $0.depth < $1.depth }
        // One bounded shadow layer, shared by the entire shell assembly. Per-shell
        // offscreen blur would multiply fill cost without improving its quiet contact.
        context.drawLayer { layer in
            layer.translateBy(x: layout.scale * 0.004, y: layout.scale * 0.009)
            layer.addFilter(.blur(radius: layout.scale * 0.012))
            for shell in shells { draw(shell, in: layer, shadowOnly: true) }
        }
        for shell in shells { draw(shell, in: context) }
    }

    private func membranes(_ family: PracticeFamily) -> [Membrane] {
        var shells: [Membrane] = []
        if family == .hands {
            // Two open cups lean into a small shared space. The roots are not a common hub.
            for side in 0..<2 {
                let sign = side == 0 ? -1.0 : 1.0
                for index in 0..<5 {
                    let i = Double(index)
                    shells.append(Membrane(
                        x: sign * (0.035 + i * 0.012), y: 0.14 - i * 0.025,
                        length: 0.39 + i * 0.024, width: 0.23 - i * 0.012,
                        angle: -Double.pi / 2 + sign * (0.72 - i * 0.25),
                        tilt: 0.22 + i * 0.085, curl: 0.18 + i * 0.026,
                        depth: 4 - i + Double(side) * 0.16,
                        tint: side == 0 && index < 2 ? 2 : (index % 2),
                        seed: i * 1.37 + Double(side) * 2.4,
                        presence: 1 - i * 0.065,
                        edgeStrength: [1.0, 0.62, 0.43, 0.22, 0.15][index]))
                }
            }
        } else if family == .feet {
            // Six deliberately unequal supports. One broad near bowl carries the
            // composition; recessed faces have quieter lips instead of parallel stripes.
            shells = [
                Membrane(x: -0.06, y: -0.10, length: 0.40, width: 0.19,
                         angle: -2.75, tilt: 0.76, curl: 0.10, depth: 0,
                         tint: 0, seed: 4.7, presence: 0.52, edgeStrength: 0.18),
                Membrane(x: 0.05, y: -0.12, length: 0.40, width: 0.21,
                         angle: -0.62, tilt: 0.60, curl: 0.17, depth: 0.5,
                         tint: 1, seed: 1.4, presence: 0.64, edgeStrength: 0.28),
                Membrane(x: -0.22, y: 0.015, length: 0.53, width: 0.16,
                         angle: -0.28, tilt: 0.72, curl: 0.13, depth: 1.2,
                         tint: 2, seed: 3.1, presence: 0.42, edgeStrength: 0.16),
                Membrane(x: 0.17, y: 0.04, length: 0.38, width: 0.27,
                         angle: -1.00, tilt: 0.43, curl: 0.24, depth: 2.6,
                         tint: 1, seed: 6.3, presence: 0.83, edgeStrength: 0.56),
                Membrane(x: -0.06, y: 0.10, length: 0.43, width: 0.21,
                         angle: -2.80, tilt: 0.40, curl: 0.20, depth: 2.9,
                         tint: 1, seed: 2.2, presence: 0.86, edgeStrength: 0.60),
                Membrane(x: -0.32, y: 0.09, length: 0.70, width: 0.31,
                         angle: -0.17, tilt: 0.67, curl: 0.24, depth: 4,
                         tint: 0, seed: 5.6, presence: 1, edgeStrength: 1)
            ]
        } else {
            // An offset glass bloom: two unequal arcs around an open, displaced centre.
            // Variable roots, angles and widths prevent the familiar stamped rosette.
            let angles = [-2.76, -2.20, -1.59, -1.03, -0.40, 0.20,
                           0.90, 1.57, 2.16, 2.79, -1.87, -0.71]
            for index in 0..<12 {
                let i = Double(index)
                let angle = angles[index]
                let inner = index >= 10
                shells.append(Membrane(
                    x: 0.025 + cos(angle + 0.45) * (inner ? 0.028 : 0.10),
                    y: 0.015 + sin(angle - 0.30) * (inner ? 0.025 : 0.07),
                    length: inner ? 0.28 : 0.35 + 0.045 * sin(i * 1.8),
                    width: inner ? 0.19 : 0.23 + 0.025 * cos(i * 1.2),
                    angle: angle, tilt: 0.25 + 0.23 * (0.5 + 0.5 * sin(i * 1.31)),
                    curl: 0.16 + 0.07 * (0.5 + 0.5 * cos(i * 0.9)),
                    depth: inner ? 3 : sin(angle) + i * 0.03,
                    tint: index == 2 || index == 8 ? 2 : index % 2,
                    seed: i * 1.83))
            }
        }
        return shells.enumerated().map { index, original in
            var shell = original
            if family == .breath {
                // The shared radius carries the full eight-second expansion. A broader
                // closed face keeps its cup visible while the fan and curl gently trail.
                let open = phase.breath.openingAmount
                let expansion = 0.72 + 0.38 * open
                shell.x *= 0.52 + 0.90 * open
                shell.y *= 0.52 + 0.90 * open
                shell.length *= expansion
                shell.width *= 0.96 + 0.14 * open
                let lag = 0.045 + 0.035 * sin(shell.seed)
                let fold = phase.foldingAmount(open, oscillator: 0, lag: lag)
                shell.angle += (fold - 0.5) * (index >= 10 ? -0.32 : 0.40)
                shell.tilt += (1 - open) * 0.35
                shell.curl += (1 - fold) * 0.085
            } else if family == .hands {
                // The roots approach, then the two unequal fans unfold away from
                // their contact. This changes their relation, not merely their size.
                let open = (1 - cos(phase.values[1])) / 2
                let side = index < 5 ? -1.0 : 1.0
                let finger = Double(index % 5)
                shell.x += side * open * 0.10
                shell.y += (1 - open) * 0.035
                shell.angle += side * (open - 0.35) * (0.48 + finger * 0.025)
                shell.length *= 0.80 + 0.26 * open
                shell.width *= 0.70 + 0.35 * open
                let lag = 0.025 + 0.012 * finger + 0.015 * side
                let fold = phase.foldingAmount(open, oscillator: 1, lag: lag)
                shell.tilt += (1 - fold) * 0.47
                shell.curl += (1 - fold) * 0.11
            } else {
                // A rolling support travels through the rear faces into the broad
                // foreground bowl. Its attachment stays low; the faces rock in depth.
                let roll = sin(phase.values[2] - Double(index) * 0.56)
                let transfer = cos(phase.values[2] - Double(index) * 0.56)
                shell.angle += roll * (index == 5 ? 0.13 : 0.21)
                shell.tilt += transfer * 0.28
                shell.curl += roll * 0.07
                shell.length *= 0.97 + transfer * 0.08
                shell.width *= 0.95 + roll * 0.13
                shell.x += roll * (index == 5 ? 0.025 : 0.045)
                if index != 5 { shell.y += transfer * 0.025 }
            }
            // A half-second authored unfurl is independent of the ongoing cycle and
            // reruns on permitted entry/foreground. It also freezes under every gate.
            shell.length *= 0.82 + 0.18 * phase.wake
            shell.width *= 0.74 + 0.26 * phase.wake
            shell.tilt += (1 - phase.wake) * 0.16
            shell.angle += (1 - phase.wake) * sin(shell.seed) * 0.075
            shell.tilt = min(1.27, max(0.08, shell.tilt))
            return shell
        }
    }

    private func draw(_ shell: Membrane, in context: GraphicsContext, shadowOnly: Bool = false) {
        var context = context
        context.opacity *= shell.presence
        let color = shell.tint == 2 ? apricot : shell.tint == 1 ? aqua : blue
        let light = shell.tint == 2 ? Color(red: 0.97, green: 0.87, blue: 0.73) : ice
        let edge = shell.tint == 2 ? Color(red: 0.55, green: 0.41, blue: 0.35) : deep
        let rotation = shell.angle
        let c = cos(rotation), s = sin(rotation)
        let tilt = cos(shell.tilt)

        // The local surface is a shallow, twisted cup. A round outer lobe, asymmetric
        // shoulders and a broad tucked root replace a rotated ellipse's flat geometry.
        func q(_ u: Double, _ v: Double, lift: Double = 0) -> CGPoint {
            let bend = shell.curl * (u * u - 0.3 * u) + 0.055 * v * v
            let radial = u * shell.length
            let lateral = (v * shell.width * tilt) + bend * sin(shell.tilt) + lift
            return layout.point(shell.x + radial * c - lateral * s,
                                shell.y + radial * s + lateral * c)
        }
        var body = Path()
        body.move(to: q(-0.08, -0.12))
        body.addCurve(to: q(0.58, -0.77), control1: q(0.07, -0.64), control2: q(0.28, -0.90))
        body.addCurve(to: q(1.03, -0.14), control1: q(0.92, -0.79), control2: q(1.08, -0.47))
        body.addCurve(to: q(0.76, 0.79), control1: q(1.02, 0.29), control2: q(0.99, 0.70))
        body.addCurve(to: q(0.08, 0.35), control1: q(0.48, 0.98), control2: q(0.17, 0.78))
        body.addCurve(to: q(-0.08, -0.12), control1: q(-0.02, 0.21), control2: q(-0.11, 0.03))
        body.closeSubpath()

        if shadowOnly {
            context.fill(body, with: .color(deep.opacity(dark ? 0.12 : 0.09)))
            return
        }

        // Transmitted mineral color: saturation lives in the thick side, not the middle.
        context.fill(body, with: .linearGradient(Gradient(stops: [
            .init(color: edge.opacity(dark ? 0.52 : 0.39), location: 0),
            .init(color: color.opacity(dark ? 0.69 : 0.58), location: 0.18),
            .init(color: light.opacity(dark ? 0.42 : 0.49), location: 0.46),
            .init(color: pearl.opacity(dark ? 0.16 : 0.34), location: 0.69),
            .init(color: color.opacity(dark ? 0.46 : 0.45), location: 0.92),
            .init(color: edge.opacity(dark ? 0.46 : 0.38), location: 1)
        ]), startPoint: q(0.42, -0.85), endPoint: q(0.56, 0.87)))

        var inside = context
        inside.clip(to: body)
        inside.fill(body, with: .radialGradient(Gradient(stops: [
            .init(color: pearl.opacity((dark ? 0.37 : 0.57) + response * 0.10), location: 0),
            .init(color: light.opacity(dark ? 0.15 : 0.25), location: 0.43),
            .init(color: color.opacity(0), location: 1)
        ]), center: q(0.74 + phase.wave(5, offset: shell.seed) * 0.10, -0.32),
                                    startRadius: 0, endRadius: layout.scale * shell.length * 0.86))

        // Curved inner reflection. This is an open, broad caustic, not an outline or vein.
        inside.opacity *= shell.edgeStrength
        var reflection = Path()
        reflection.move(to: q(0.08, 0.28))
        reflection.addCurve(to: q(0.96, 0.02), control1: q(0.41, 0.50), control2: q(0.85, 0.54))
        reflection.addCurve(to: q(0.52, 0.48), control1: q(0.86, 0.60), control2: q(0.66, 0.70))
        reflection.addCurve(to: q(0.08, 0.28), control1: q(0.30, 0.62), control2: q(0.14, 0.45))
        reflection.closeSubpath()
        inside.fill(reflection, with: .linearGradient(Gradient(stops: [
            .init(color: pearl.opacity(0), location: 0),
            .init(color: pearl.opacity(dark ? 0.18 : 0.25), location: 0.57),
            .init(color: ice.opacity(dark ? 0.40 : 0.43), location: 0.83),
            .init(color: color.opacity(0.12), location: 1)
        ]), startPoint: q(0.18, 0.0), endPoint: q(0.65, 0.66)))

        // The front lip turns back over the transmitted face: a narrow shaded crescent.
        var fold = Path()
        fold.move(to: q(0.08, 0.35))
        fold.addCurve(to: q(0.76, 0.79), control1: q(0.17, 0.78), control2: q(0.48, 0.98))
        fold.addCurve(to: q(1.03, -0.14), control1: q(0.99, 0.70), control2: q(1.02, 0.29))
        fold.addCurve(to: q(0.73, 0.60), control1: q(0.97, 0.29), control2: q(0.91, 0.55))
        fold.addCurve(to: q(0.08, 0.35), control1: q(0.49, 0.78), control2: q(0.23, 0.67))
        fold.closeSubpath()
        var edgeContext = context
        edgeContext.opacity *= shell.edgeStrength
        edgeContext.fill(fold, with: .linearGradient(Gradient(stops: [
            .init(color: edge.opacity(dark ? 0.42 : 0.29), location: 0),
            .init(color: color.opacity(dark ? 0.52 : 0.47), location: 0.38),
            .init(color: light.opacity(dark ? 0.55 : 0.72), location: 0.79),
            .init(color: pearl.opacity(dark ? 0.76 : 0.88), location: 1)
        ]), startPoint: q(0.50, 0.44), endPoint: q(0.66, 0.85)))

        var rim = Path()
        rim.move(to: q(0.08, -0.47))
        rim.addCurve(to: q(0.58, -0.77), control1: q(0.22, -0.80), control2: q(0.38, -0.84))
        rim.addCurve(to: q(1.03, -0.14), control1: q(0.92, -0.79), control2: q(1.08, -0.47))
        edgeContext.stroke(rim, with: .linearGradient(Gradient(stops: [
            .init(color: pearl.opacity(0), location: 0),
            .init(color: pearl.opacity(dark ? 0.78 : 0.93), location: 0.46),
            .init(color: light.opacity(dark ? 0.24 : 0.39), location: 0.86),
            .init(color: pearl.opacity(0), location: 1)
        ]), startPoint: q(0.04, -0.48), endPoint: q(1.04, 0)),
                       style: StrokeStyle(lineWidth: max(0.55, layout.scale * 0.0020), lineCap: .round))

        // The grounded attachment gives the transparent objects a dark, finite interior.
        var root = context
        root.clip(to: body)
        root.fill(body, with: .radialGradient(Gradient(colors: [
            edge.opacity(dark ? 0.25 : 0.14), edge.opacity(0)
        ]), center: q(-0.04, 0.08), startRadius: 0, endRadius: layout.scale * shell.length * 0.38))
    }
}
