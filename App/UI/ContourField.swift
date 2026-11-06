import SwiftUI

/// Original mathematical line studies; decorative time never directs the user's breath.
struct ContourField: View {
    let family: PracticeFamily
    var animated = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var scheme
    @State private var origin = Date()

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 15, paused: !animated || reduceMotion || scenePhase != .active)) { timeline in
            let time = animated && !reduceMotion && scenePhase == .active ? timeline.date.timeIntervalSince(origin) : 0
            Canvas { context, size in
                let palette = PaperPalette(scheme)
                let scale = min(size.width, size.height)
                let unit = CGRect(x: (size.width - scale) / 2, y: (size.height - scale) / 2, width: scale, height: scale)
                func point(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: unit.minX + x * scale, y: unit.minY + y * scale) }
                func stroke(_ path: Path, _ opacity: Double = 0.55, _ color: Color? = nil, _ width: Double = 0.9) {
                    context.stroke(path, with: .color((color ?? palette.moss).opacity(opacity)), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
                }
                switch family {
                case .hands:
                    // Two contour families meet without touching a fixed breathing cadence.
                    for side in 0..<2 {
                        for i in 0..<20 {
                            let n = Double(i)
                            var path = Path()
                            for j in 0...100 {
                                let v = Double(j) / 100
                                let bend = sin(v * .pi) * (0.17 + n * 0.002)
                                let drift = sin(time * 0.075 + v * 3 + Double(side)) * 0.008
                                let x = side == 0 ? 0.1 + n * 0.012 + bend + drift : 0.9 - n * 0.012 - bend + drift
                                let p = point(x, 0.12 + v * 0.76)
                                if j == 0 { path.move(to: p) } else { path.addLine(to: p) }
                            }
                            stroke(path, 0.22 + n * 0.018, side == 0 ? palette.moss : palette.clay)
                        }
                    }
                case .feet:
                    for i in 0..<27 {
                        let n = Double(i)
                        var path = Path()
                        for j in 0...100 {
                            let x = Double(j) / 100
                            let arch = exp(-pow((x - 0.48) * 3, 2)) * (0.13 + n * 0.003)
                            let y = 0.27 + n * 0.017 + arch + sin(x * 5 + time * 0.06) * 0.009
                            let p = point(0.07 + x * 0.86, y)
                            if j == 0 { path.move(to: p) } else { path.addLine(to: p) }
                        }
                        stroke(path, 0.2 + n * 0.017)
                    }
                case .sound:
                    for cluster in 0..<3 {
                        let cx = [0.27, 0.7, 0.52][cluster]
                        let cy = [0.38, 0.4, 0.74][cluster]
                        for i in 0..<13 {
                            let radius = 0.025 + Double(i) * 0.018
                            var path = Path()
                            let start = Double(cluster) * 1.8 + sin(time * 0.04) * 0.08
                            path.addArc(center: point(cx, cy), radius: radius * scale, startAngle: .radians(start), endAngle: .radians(start + 4.1), clockwise: false)
                            stroke(path, 0.65 - Double(i) * 0.035, cluster == 1 ? palette.clay : palette.moss)
                        }
                    }
                case .sight:
                    let drift = sin(time * 0.045) * 0.018
                    let panel = Path(CGRect(x: unit.minX + scale * (0.27 + drift), y: unit.minY + scale * 0.16, width: scale * 0.45, height: scale * 0.64))
                    context.fill(panel, with: .color(palette.clay.opacity(scheme == .dark ? 0.1 : 0.07)))
                    for i in 0..<26 {
                        let n = Double(i)
                        var path = Path()
                        for j in 0...100 {
                            let y = Double(j) / 100
                            let x = 0.12 + n * 0.027 + 0.075 * sin(y * 4.2 + n * 0.065 + time * 0.045)
                            let p = point(x, 0.07 + y * 0.86)
                            if j == 0 { path.move(to: p) } else { path.addLine(to: p) }
                        }
                        stroke(path, 0.2 + sin(n / 26 * .pi) * 0.45)
                    }
                case .breath:
                    for i in 0..<25 {
                        let n = Double(i)
                        var path = Path()
                        for j in 0...110 {
                            let x = Double(j) / 110
                            let wave = sin(x * 5.1 + n * 0.08 + time * 0.065) * 0.09 + sin(x * 9 + n * 0.11 - time * 0.027) * 0.025
                            let p = point(0.05 + x * 0.9, 0.22 + n * 0.023 + wave)
                            if j == 0 { path.move(to: p) } else { path.addLine(to: p) }
                        }
                        stroke(path, 0.2 + sin(n / 25 * .pi) * 0.45)
                    }
                case .emotion:
                    for cluster in 0..<3 {
                        for i in 0..<12 {
                            let n = Double(i)
                            var path = Path()
                            for j in 0...120 {
                                let a = Double(j) / 120 * .pi * 2
                                let r = 0.09 + n * 0.011 + sin(a * 3 + Double(cluster) + time * 0.045) * 0.017
                                let cx = [0.37, 0.63, 0.49][cluster]
                                let cy = [0.4, 0.43, 0.64][cluster]
                                let p = point(cx + cos(a) * r, cy + sin(a) * r * 0.8)
                                if j == 0 { path.move(to: p) } else { path.addLine(to: p) }
                            }
                            path.closeSubpath()
                            stroke(path, 0.24 + n * 0.025, cluster == 1 ? palette.clay : palette.moss)
                        }
                    }
                }
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}
