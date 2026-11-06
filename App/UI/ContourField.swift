import SwiftUI

/// Original translucent blooms and flowing light. Decorative motion has no breathing cadence.
struct ContourField: View {
    let family: PracticeFamily
    var animated = true
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        MotionTimeline(animated: animated) { time in
            Canvas { context, size in
                MindfulLight(size: size, dark: scheme == .dark, time: time)
                    .draw(family, in: context)
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

/// One Canvas, a bounded number of paths, and no offscreen SwiftUI view hierarchy.
private struct MindfulLight {
    let size: CGSize
    let dark: Bool
    let time: Double
    private var scale: Double { min(size.width, size.height) }
    private var aqua: Color { Color(red: 0.32, green: 0.86, blue: 0.81) }
    private var teal: Color { Color(red: 0.035, green: 0.53, blue: 0.53) }
    private var blue: Color { Color(red: 0.20, green: 0.49, blue: 0.71) }
    private var mint: Color { Color(red: 0.73, green: 0.92, blue: 0.79) }
    private var amber: Color { Color(red: 0.84, green: 0.65, blue: 0.37) }
    private var pearl: Color { Color(red: 0.89, green: 0.99, blue: 0.94) }

    private func p(_ x: Double, _ y: Double) -> CGPoint {
        CGPoint(x: (size.width - scale) / 2 + x * scale,
                y: (size.height - scale) / 2 + y * scale)
    }

    func draw(_ family: PracticeFamily, in context: GraphicsContext) {
        guard scale > 0 else { return }
        switch family {
        case .breath, .hands, .feet: bloom(family, in: context)
        case .sound, .sight, .emotion: flowingLight(family, in: context)
        }
    }

    private func glow(_ context: GraphicsContext, center: CGPoint, radius: Double, color: Color, opacity: Double) {
        let r = radius * scale
        let path = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: 2 * r, height: 2 * r))
        context.fill(path, with: .radialGradient(Gradient(stops: [
            .init(color: color.opacity(opacity), location: 0),
            .init(color: color.opacity(opacity * 0.36), location: 0.46),
            .init(color: color.opacity(0), location: 1)
        ]), center: center, startRadius: 0, endRadius: r))
    }

    private func bloom(_ family: PracticeFamily, in context: GraphicsContext) {
        // Incommensurate, slow changes avoid a repeated inhale/exhale instruction.
        let opening = 0.5 + 0.31 * sin(time * 0.23 + 0.4) + 0.15 * sin(time * 0.137 + 1.2)
        let turn = sin(time * 0.085) * 0.15
        let centerY = family == .feet ? 0.68 : 0.50
        glow(context, center: p(0.5, centerY - 0.04), radius: 0.43, color: aqua, opacity: dark ? 0.16 : 0.13)

        if family == .breath {
            // Seven rounded outer petals, seven offset inner facets: an airy glass rosette.
            for layer in 0..<2 {
                for index in 0..<7 {
                    let i = Double(index)
                    let angle = i * .pi * 2 / 7 + turn + Double(layer) * 0.39
                    let length = (layer == 0 ? 0.30 : 0.245) + opening * 0.055
                    let offset = 0.015 + opening * 0.043
                    petal(context, center: p(0.5, centerY), angle: angle,
                          length: length, width: (layer == 0 ? 0.151 : 0.125) + opening * 0.012,
                          offset: offset, color: index.isMultiple(of: 3) ? blue : teal,
                          light: index.isMultiple(of: 2) ? aqua : mint,
                          opacity: layer == 0 ? 0.58 : 0.47)
                }
            }
            glow(context, center: p(0.5, 0.5), radius: 0.145, color: pearl, opacity: dark ? 0.24 : 0.29)
        } else if family == .hands {
            // Two cupped fans lean toward each other; their overlaps are the point of contact.
            for side in 0..<2 {
                for index in 0..<5 {
                    let n = Double(index)
                    let mirror = side == 0 ? 1.0 : -1.0
                    let angle = -(.pi / 2) + mirror * (0.27 + n * 0.29 + opening * 0.16)
                    let cx = side == 0 ? 0.39 - opening * 0.018 : 0.61 + opening * 0.018
                    petal(context, center: p(cx, 0.64), angle: angle + turn * mirror,
                          length: 0.31 + sin(n + opening) * 0.028, width: 0.105,
                          offset: 0.012 + opening * 0.025,
                          color: side == 0 ? teal : blue, light: side == 0 ? mint : aqua,
                          opacity: 0.57)
                }
            }
            glow(context, center: p(0.5, 0.52), radius: 0.15, color: mint, opacity: 0.23)
        } else {
            // A broad, low lotus opens above its point of support, with a still reflection.
            glow(context, center: p(0.5, 0.76), radius: 0.26, color: teal, opacity: 0.12)
            for layer in 0..<2 {
                for index in 0..<7 {
                    let n = Double(index) - 3
                    let angle = -(.pi / 2) + n * (0.27 + opening * 0.035) + turn * 0.2
                    petal(context, center: p(0.5, centerY + Double(layer) * 0.022), angle: angle,
                          length: (layer == 0 ? 0.38 : 0.27) - abs(n) * 0.014,
                          width: layer == 0 ? 0.104 : 0.094, offset: opening * 0.019,
                          color: index.isMultiple(of: 3) ? blue : teal,
                          light: layer == 0 ? aqua : mint, opacity: layer == 0 ? 0.56 : 0.46)
                }
            }
        }
    }

    /// A rounded, asymmetrical lens; curvature and layered transmission give each petal depth.
    private func petal(_ context: GraphicsContext, center: CGPoint, angle: Double, length: Double,
                       width: Double, offset: Double, color: Color, light: Color, opacity: Double) {
        func q(_ radial: Double, _ lateral: Double) -> CGPoint {
            CGPoint(x: center.x + ((radial + offset) * cos(angle) - lateral * sin(angle)) * scale,
                    y: center.y + ((radial + offset) * sin(angle) + lateral * cos(angle)) * scale)
        }
        var path = Path()
        path.move(to: q(-0.046, 0))
        path.addCurve(to: q(length * 0.78, -width * 0.66),
                      control1: q(-0.025, -width * 1.02), control2: q(length * 0.53, -width * 1.23))
        path.addCurve(to: q(length, 0), control1: q(length * 0.96, -width * 0.44), control2: q(length, -width * 0.20))
        path.addCurve(to: q(length * 0.62, width * 0.91),
                      control1: q(length * 1.02, width * 0.53), control2: q(length * 0.83, width * 0.97))
        path.addCurve(to: q(-0.046, 0), control1: q(length * 0.21, width * 1.04), control2: q(-0.055, width * 0.52))
        path.closeSubpath()
        context.fill(path, with: .linearGradient(Gradient(stops: [
            .init(color: color.opacity(opacity * 0.72), location: 0),
            .init(color: color.opacity(opacity * 0.45), location: 0.32),
            .init(color: light.opacity(opacity * (dark ? 0.86 : 0.72)), location: 0.72),
            .init(color: pearl.opacity(opacity * (dark ? 0.47 : 0.55)), location: 1)
        ]), startPoint: q(-0.05, -width), endPoint: q(length, width * 0.6)))
        context.stroke(path, with: .linearGradient(Gradient(colors: [
            light.opacity(dark ? 0.05 : 0.09), pearl.opacity(dark ? 0.52 : 0.74),
            light.opacity(0.13), color.opacity(0.18)
        ]), startPoint: q(length, -width), endPoint: q(0, width)), lineWidth: max(0.65, scale * 0.003))
        // A second, narrow reflective arc never outlines the whole shape.
        var glint = Path()
        glint.move(to: q(length * 0.20, -width * 0.80))
        glint.addCurve(to: q(length * 0.97, -width * 0.10),
                       control1: q(length * 0.65, -width * 1.13), control2: q(length * 0.96, -width * 0.50))
        context.stroke(glint, with: .linearGradient(Gradient(colors: [pearl.opacity(0), pearl.opacity(dark ? 0.30 : 0.44), pearl.opacity(0)]),
                                                   startPoint: q(0, -width), endPoint: q(length, 0)), lineWidth: max(0.6, scale * 0.0023))
    }

    private func flowingLight(_ family: PracticeFamily, in context: GraphicsContext) {
        // Each ribbon is a filled, tapered surface. Travelling waves advect its silhouette,
        // while narrower inner surfaces move at different rates, like light inside water.
        let count = family == .emotion ? 5 : 6
        glow(context, center: p(0.48 + sin(time * 0.13) * 0.07, 0.48), radius: 0.44, color: aqua, opacity: dark ? 0.16 : 0.13)
        if family == .emotion { cloudBodies(in: context) }
        for layer in 0..<count {
            let n = Double(layer)
            let color: Color = family == .emotion && layer == 3 ? amber : (layer.isMultiple(of: 3) ? blue : teal)
            let light: Color = family == .emotion && layer == 3 ? mint : (layer.isMultiple(of: 2) ? aqua : mint)
            let ribbon = ribbonPath(family, layer: n, inset: 1)
            // A softly diffused copy surrounds a clearly defined translucent body.
            var haze = context
            haze.addFilter(.blur(radius: scale * 0.024))
            haze.fill(ribbon, with: .linearGradient(Gradient(colors: [color.opacity(0), color.opacity(dark ? 0.30 : 0.18), light.opacity(dark ? 0.35 : 0.24), light.opacity(0)]),
                                                   startPoint: p(0.12, 0.74), endPoint: p(0.84, 0.23)))
            context.fill(ribbon, with: .linearGradient(Gradient(stops: [
                .init(color: color.opacity(0), location: 0),
                .init(color: color.opacity(dark ? 0.27 : 0.21), location: 0.18),
                .init(color: light.opacity(dark ? 0.43 : 0.38), location: 0.54),
                .init(color: color.opacity(dark ? 0.22 : 0.24), location: 0.82),
                .init(color: light.opacity(0), location: 1)
            ]), startPoint: p(0.13, 0.79), endPoint: p(0.84, 0.16)))
            let core = ribbonPath(family, layer: n + 0.13, inset: 0.26)
            var bloom = context
            bloom.addFilter(.blur(radius: scale * 0.008))
            bloom.fill(core, with: .linearGradient(Gradient(colors: [light.opacity(0), light.opacity(dark ? 0.38 : 0.31), pearl.opacity(dark ? 0.43 : 0.49), light.opacity(0)]),
                                                   startPoint: p(0.15, 0.75), endPoint: p(0.81, 0.23)))
        }
        // Local light pools travel independently of the ribbons rather than scaling the field.
        for index in 0..<3 {
            let n = Double(index)
            let cx = 0.5 + cos(time * (0.10 + n * 0.019) + n * 2.1) * 0.19
            let cy = 0.5 + sin(time * (0.13 + n * 0.013) + n * 2.1) * 0.15
            glow(context, center: p(cx, cy), radius: 0.20, color: index == 1 ? mint : aqua, opacity: dark ? 0.17 : 0.13)
        }
    }

    private func cloudBodies(in context: GraphicsContext) {
        for index in 0..<3 {
            let n = Double(index)
            let phase = n * .pi * 2 / 3
            let cx = 0.5 + cos(time * 0.11 + phase) * 0.095
            let cy = 0.5 + sin(time * 0.14 + phase) * 0.085
            var cloud = Path()
            for sample in 0...48 {
                let angle = Double(sample) / 48 * .pi * 2
                let radius = 0.18 + sin(angle * 3 + time * 0.21 + phase) * 0.029
                    + cos(angle * 2 - time * 0.17 + phase) * 0.024
                let point = p(cx + cos(angle) * radius, cy + sin(angle) * radius * 0.91)
                if sample == 0 { cloud.move(to: point) } else { cloud.addLine(to: point) }
            }
            cloud.closeSubpath()
            var mist = context
            mist.addFilter(.blur(radius: scale * 0.026))
            let hue = index == 0 ? blue : index == 1 ? aqua : amber
            mist.fill(cloud, with: .radialGradient(Gradient(stops: [
                .init(color: hue.opacity(dark ? 0.27 : 0.20), location: 0),
                .init(color: hue.opacity(dark ? 0.21 : 0.14), location: 0.50),
                .init(color: mint.opacity(0.02), location: 1)
            ]), center: p(cx - 0.04, cy - 0.03), startRadius: 0, endRadius: scale * 0.24))
        }
    }

    private func ribbonPath(_ family: PracticeFamily, layer: Double, inset: Double) -> Path {
        // 49 points per edge; no random samples or per-frame allocation of images/textures.
        let samples = 48
        func edge(_ u: Double, _ side: Double) -> CGPoint {
            let phase = layer * 0.78
            let wave = sin(u * 6.7 - time * 0.32 + phase)
            let undertow = sin(u * 10.8 + time * 0.19 + phase * 1.7)
            let taper = pow(max(0, sin(u * .pi)), 0.72)
            let thickness = (0.038 + 0.019 * (1 + sin(u * 5.3 - time * 0.23 + phase))) * taper * inset
            let x: Double
            let y: Double
            if family == .sound {
                x = 0.09 + u * 0.82
                y = 0.30 + layer * 0.066 + wave * 0.105 + undertow * 0.027 + side * thickness
            } else if family == .sight {
                x = 0.20 + layer * 0.086 + sin(u * 5.2 + time * 0.23 + phase) * 0.12 + side * thickness
                y = 0.10 + u * 0.80 + cos(u * 3.5 + phase - time * 0.12) * 0.022
            } else {
                let angle = u * .pi * 1.43 + phase * 0.86 + time * (0.040 + layer * 0.007)
                let radius = 0.16 + layer * 0.023 + wave * 0.047 + side * thickness
                x = 0.5 + cos(angle) * radius + sin(time * 0.13 + phase) * 0.035
                y = 0.5 + sin(angle) * radius * 0.88 + undertow * 0.033
            }
            return p(x, y)
        }
        var path = Path()
        path.move(to: edge(0, 1))
        for index in 1...samples { path.addLine(to: edge(Double(index) / Double(samples), 1)) }
        for index in stride(from: samples, through: 0, by: -1) { path.addLine(to: edge(Double(index) / Double(samples), -1)) }
        path.closeSubpath()
        return path
    }
}
