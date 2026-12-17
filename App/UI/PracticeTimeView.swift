import SwiftUI

/// Duration is chosen by the reader. The menu does not count down.
struct LengthMenu: View {
    let model: AppModel
    var identifier: String?
    var inPractice = false
    var restart: ((PracticeLength) -> Void)?
    var presenting: ((Bool) -> Void)?
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    @State private var choosing = false
    var body: some View {
        Button {
            model.feedback(.selection)
            presenting?(true)
            choosing = true
        } label: {
            HStack(spacing: 6) {
                if inPractice, model.preferences.practiceLength != .free {
                    Text(model.preferences.timePicture.title)
                    Text("·").accessibilityHidden(true)
                }
                Text(model.preferences.practiceLength.title)
                Image(systemName: "chevron.down").font(.system(size: 10, weight: .medium))
                    .accessibilityHidden(true)
            }
            .font(.subheadline.weight(inPractice ? .regular : .medium))
            .frame(minWidth: 64, minHeight: 46)
            .contentShape(Rectangle())
        }
        .buttonStyle(FastPressStyle()).accessibilityLabel("练习时长")
        .accessibilityValue(model.preferences.practiceLength.title)
        .accessibilityHint("可选落花或流水，也可以不限时")
        .accessibilityIdentifier(identifier ?? (inPractice ? "session.duration" : "home.duration"))
        .sheet(isPresented: $choosing, onDismiss: { presenting?(false) }) {
            DurationChoices(model: model, inPractice: inPractice) { choice, style in
                let changed = choice != model.preferences.practiceLength
                var preferences = model.preferences
                preferences.practiceLength = choice
                preferences.timePicture = style
                model.preferences = preferences
                if changed { restart?(choice) }
                choosing = false
            }
            .preferredColorScheme(model.colorScheme)
        }
        .onChange(of: model.presentation.current) { _, _ in choosing = false }
        .onChange(of: model.presentation.practiceLinkRevision) { _, _ in choosing = false }
        .onChange(of: model.routeMessage) { _, error in if error != nil { choosing = false } }
    }
}

private struct DurationChoices: View {
    let model: AppModel
    let inPractice: Bool
    let commit: (PracticeLength, TimePicture) -> Void
    @State private var length: PracticeLength
    @State private var picture: TimePicture
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    @Environment(\.accessibilityReduceMotion) private var reduce
    private var paper: PaperPalette { PaperPalette(scheme, tone) }

    init(model: AppModel, inPractice: Bool, commit: @escaping (PracticeLength, TimePicture) -> Void) {
        self.model = model
        self.inPractice = inPractice
        self.commit = commit
        _length = State(initialValue: model.preferences.practiceLength)
        _picture = State(initialValue: model.preferences.timePicture)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 13) {
                HStack {
                    Text("想停留多久？").font(.reading(24, relativeTo: .title2)).accessibilityAddTraits(.isHeader)
                    Spacer()
                    RoundAction(symbol: "xmark", title: "取消") { dismiss() }
                        .accessibilityIdentifier("duration.cancel")
                }
                let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: size.isAccessibilitySize ? 2 : 3)
                LazyVGrid(columns: columns, spacing: 9) {
                    ForEach(PracticeLength.allCases.filter { $0 != .free }) { span in
                        let selected = span == length
                        Button { length = span; model.feedback(.selection) } label: {
                            Text(span.title).font(.body.weight(selected ? .medium : .regular))
                                .foregroundStyle(selected ? paper.onAccent : paper.ink)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, minHeight: 47)
                                .background(selected ? paper.accent : paper.wash,
                                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }.buttonStyle(FastPressStyle()).accessibilityAddTraits(selected ? .isSelected : [])
                            .accessibilityIdentifier("duration.\(span.rawValue)")
                    }
                }
                Button {
                    length = length == .free ? .minute : .free
                    model.feedback(.selection)
                } label: {
                    HStack {
                        Text("不限时").font(.body)
                        Spacer()
                        Image(systemName: length == .free ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(length == .free ? paper.accent : paper.secondary)
                    }
                    .frame(minHeight: 44).contentShape(Rectangle())
                }.buttonStyle(FastPressStyle()).accessibilityIdentifier("duration.0")
                    .accessibilityAddTraits(length == .free ? .isSelected : [])
                if length != .free {
                    Text("时间的样子").font(.reading(19, relativeTo: .headline))
                        .accessibilityAddTraits(.isHeader).padding(.top, 6)
                    let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 12))
                    layout {
                        preview(.petals)
                        preview(.current)
                    }
                    Text(picture.detail)
                        .font(.subheadline).lineSpacing(4).foregroundStyle(paper.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text("不必看时间。想离开时，轻点左上角。")
                        .font(.body).lineSpacing(5).foregroundStyle(paper.secondary)
                }
                Text(inPractice && length != model.preferences.practiceLength ?
                     "更改时长后重新计时，下次沿用这个选择。" : "练习和静坐都会沿用你的选择。")
                    .font(.footnote).foregroundStyle(paper.secondary)
                PrimaryButton(title: "确定") { model.feedback(.selection); commit(length, picture) }
                    .frame(maxWidth: .infinity).padding(.top, 4)
                    .accessibilityIdentifier("duration.apply")
            }
            .padding(.horizontal, 26).padding(.top, 25).padding(.bottom, 30)
        }
        .scrollBounceBehavior(.basedOnSize)
        .foregroundStyle(paper.ink).tint(paper.accent)
        .presentationBackground(paper.ground)
        .presentationDragIndicator(.visible)
        .presentationDetents(size.isAccessibilitySize ? [.large] : [.height(602), .large])
    }

    private func preview(_ style: TimePicture) -> some View {
        let selected = style == picture
        return Button {
            picture = style
            model.feedback(.selection)
        } label: {
            VStack(spacing: 6) {
                MotionTimeline(animated: !reduce && model.preferences.motionEnabled, frameInterval: 1/20) { phase in
                    let progress = (phase / 14 + 0.23).truncatingRemainder(dividingBy: 1)
                    WaterStudy(picture: style, progress: progress,
                               phase: phase, ink: SilkInk(night: paper.dark, warmScene: style == .petals), moving: !reduce && model.preferences.motionEnabled, span: 14)
                        .opacity(min(1, 27 * min(progress, 1 - progress)))
                }.frame(height: 51).padding(.horizontal, 5)
                HStack(spacing: 5) {
                    if selected { Image(systemName: "checkmark").font(.footnote.weight(.medium)) }
                    Text(style.title).font(.body)
                }.foregroundStyle(selected ? paper.accent : paper.secondary)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 9)
            .background(selected ? paper.wash : Color.clear, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(selected ? paper.accent : paper.line, lineWidth: 0.8))
        }
        .buttonStyle(FastPressStyle()).accessibilityLabel(style.title)
        .accessibilityAddTraits(selected ? .isSelected : []).accessibilityIdentifier("duration.\(style.rawValue)")
    }
}

/// Each picture samples the same monotonic visit time, even if switched mid-flight.
struct PassingTime: View {
    let time: PracticeTime
    let picture: TimePicture
    let animated: Bool
    var identifier = "session.timePicture"
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone

    var body: some View {
        if time.isTimed {
            TimelineView(.animation(minimumInterval: animated ? 1.0 / 24 : 1.0,
                                    paused: !time.running)) { _ in
                let now = ProcessInfo.processInfo.systemUptime
                let fraction = time.fraction(at: now)
                let phase = animated ? time.elapsed(at: now) : 0
                let progress = animated || fraction >= 1 ? fraction : floor(fraction * 6) / 6
                WaterStudy(picture: picture, progress: progress, phase: phase,
                           ink: SilkInk(night: scheme == .dark, warmScene: picture == .petals), moving: animated, span: time.duration ?? 60)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(picture.title + "计时")
                    .accessibilityValue(description(fraction))
            }
            .frame(maxWidth: 284, minHeight: 49, maxHeight: 74)
            .accessibilityIdentifier(identifier)
        }
    }

    private func description(_ fraction: Double) -> String {
        if time.finished { return "这段时间到了" }
        if !time.running { return "已暂停" }
        if fraction < 0.18 { return "刚刚开始" }
        if fraction < 0.5 { return "还没过半" }
        if fraction < 0.8 { return "已经过半" }
        return "快到尾声了"
    }
}

struct WaterStudy: View {
    let picture: TimePicture
    let progress: Double
    let phase: Double
    let ink: SilkInk
    var moving = true
    var span = 12.0

    var body: some View {
        Canvas { ctx, size in
            let w = size.width
            let h = size.height
            guard w > 0, h > 0 else { return }
            let surface = 0.74 * h
            let left = 0.105 * w
            let travel = w - 2 * left
            let u = min(1, max(0, progress))
            let spread = 0.78
            let angle = phase * 0.8
            func water(_ x: Double) -> Double {
                surface + 1.8 * sin(7 * x / w + angle) + 0.7 * sin(15 * x / w - angle)
            }
            // Translucent folds of water share the same moving crest. The
            // lower edges are deliberately out of phase, like a reflection.
            for layer in 0..<3 {
                let offset = Double(layer)
                let opacity = (picture == .petals ? 0.32 : 0.43) - offset * 0.069
                var ribbon = Path()
                for j in 0...56 {
                    let x = w * Double(j) / 56
                    let y = water(x) + offset * (2.5 + 2.35 * sin(8 * x / w + angle + offset))
                    let p = CGPoint(x: x, y: y)
                    if j == 0 { ribbon.move(to: p) } else { ribbon.addLine(to: p) }
                }
                for j in (0...56).reversed() {
                    let x = w * Double(j) / 56
                    let y = water(x) + offset * (2.5 + 2.35 * sin(8 * x / w + angle + offset))
                    let thickness = (2.65 + 1.9 * cos(16 * x / w - angle + offset)) * sin(.pi * x / w)
                    ribbon.addLine(to: CGPoint(x: x, y: y + thickness))
                }
                ribbon.closeSubpath()
                let gradient = Gradient(colors: [ink.middle.opacity(0), ink.middle.opacity(opacity),
                                                 ink.pale.opacity(opacity), ink.deep.opacity(opacity),
                                                 ink.middle.opacity(0)])
                ctx.fill(ribbon, with: .linearGradient(gradient, startPoint: .zero, endPoint: CGPoint(x: w, y: 0)))
            }

            switch picture {
            case .petals:
                for i in 0..<6 {
                    let n = Double(i)
                    let part = u * 6 - n
                    let seconds = span / 6
                    let toLanding = (1 - part) * seconds
                    guard toLanding > -2.4 else { continue }
                    let flight = moving ? min(1, max(0, part)) : (part >= 1 ? 1.0 : 0.0)
                    let fall = flight * flight * (3 - 2 * flight)
                    let x = w * 0.5 + (n - 2.5) * travel * spread / 5
                    let y = h * (0.29 - 0.09 * sin(n * 0.76) + 0.038 * cos(n * 3.4))
                    let direction = i.isMultiple(of: 2) ? 1.0 : -1.0
                    let landingX = x + direction * 5
                    let destination = CGPoint(x: landingX, y: water(landingX))
                    if part < 1 {
                        let breeze = moving ? sin(0.95 * phase + n * 1.8) : 0
                        let drift = (7 * sin(2.8 * .pi * flight) + 4 * sin(4.2 * .pi * flight + n)) * sin(.pi * flight)
                        let px = x + direction * (5 * fall + drift) + 1.6 * breeze * (1 - fall)
                        let py = y + (destination.y - y) * fall + 2 * breeze * (1 - fall)
                        let spin = n * 0.26 + 0.16 * breeze + direction * (2.5 + 0.22 * n) * fall
                        // The fold turns in the air. It only dissolves on contact, even on a long sit.
                        let turn = cos(0.95 * n + 0.26 * breeze + 5.4 * fall)
                        if fall > 0.52 {
                            reflection(&ctx, center: .init(x: px, y: destination.y + 2),
                                       radius: 7.5 + 3 * fall, opacity: 0.24 * sin((fall - 0.52) / 0.48 * .pi))
                        }
                        petal(&ctx, center: CGPoint(x: px, y: py), rotation: -2.2 + spin,
                              size: min(11.8, w * 0.052), fold: turn, opacity: min(1, toLanding / min(1.1, seconds * 0.22)))
                    }
                    let ring = (0.5 - toLanding) / 2.85
                    if moving, ring > 0, u < 1 { waves(&ctx, at: destination, age: ring) }
                }
            case .current:
                let x = left + travel * u
                let y = water(x) - 3
                var trail = Path()
                trail.move(to: CGPoint(x: left, y: water(left)))
                for i in 1...50 {
                    let px = left + travel * u * Double(i) / 50
                    trail.addLine(to: CGPoint(x: px, y: water(px)))
                }
                let trailColor = Gradient(colors: [ink.middle.opacity(0.06), ink.deep.opacity(0.44)])
                ctx.stroke(trail, with: .linearGradient(trailColor, startPoint: .init(x: left, y: y),
                                                       endPoint: .init(x: max(left + 1, x), y: y)),
                           style: StrokeStyle(lineWidth: 1.45, lineCap: .round))
                reflection(&ctx, center: .init(x: x, y: y + 5), radius: 17, opacity: 0.31)
                leaf(&ctx, center: CGPoint(x: x, y: y), rotation: -0.35 + 0.17 * sin(phase * 1.2),
                     size: min(15, w * 0.064), opacity: 1)
                if moving, u < 1 {
                    waves(&ctx, at: CGPoint(x: x - 8, y: y + 3), age: (phase / 2.9).truncatingRemainder(dividingBy: 1))
                }
            }
        }
    }

    private func reflection(_ ctx: inout GraphicsContext, center: CGPoint, radius: Double, opacity: Double) {
        var reflected = ctx
        reflected.translateBy(x: center.x, y: center.y)
        reflected.scaleBy(x: 1, y: 0.21)
        let region = CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2)
        reflected.fill(Path(ellipseIn: region), with: .radialGradient(
            Gradient(colors: [ink.middle.opacity(opacity), ink.middle.opacity(0)]),
            center: .zero, startRadius: 0, endRadius: radius))
    }

    private func petal(_ ctx: inout GraphicsContext, center: CGPoint, rotation: Double,
                       size: Double, fold: Double, opacity: Double) {
        var petal = ctx
        petal.translateBy(x: center.x, y: center.y)
        petal.rotate(by: .radians(rotation))
        petal.scaleBy(x: size, y: size * (0.67 + 0.3 * abs(fold)))
        petal.opacity = opacity
        let stem = CGPoint(x: -1, y: 0.11)
        let lip = CGPoint(x: 0.85, y: -0.07)
        let notch = CGPoint(x: 0.72, y: -0.24)
        var cup = Path()
        cup.move(to: stem)
        cup.addCurve(to: notch, control1: CGPoint(x: -0.38, y: -0.79), control2: CGPoint(x: 0.65, y: -1.15))
        cup.addQuadCurve(to: lip, control: CGPoint(x: 0.67, y: 0.01))
        cup.addCurve(to: stem, control1: CGPoint(x: 1.05, y: 0.8), control2: CGPoint(x: -0.20, y: 0.93))
        let gleam = CGPoint(x: 0.32 - 0.19 * fold, y: -0.54 + 0.22 * fold)
        let wash = Gradient(stops: [
            .init(color: ink.milk, location: 0),
            .init(color: ink.pale, location: 0.34),
            .init(color: ink.middle, location: 0.61),
            .init(color: ink.deep, location: 0.92)
        ])
        petal.fill(cup, with: .radialGradient(wash, center: gleam, startRadius: 0, endRadius: 1.31))
        petal.clip(to: cup)
        let curl = 0.73 * fold - 0.14
        var foldLine = Path()
        foldLine.move(to: stem)
        foldLine.addQuadCurve(to: lip, control: CGPoint(x: 0.09, y: curl))
        foldLine.addQuadCurve(to: stem, control: CGPoint(x: 0.04, y: curl + 1.85))
        let underside = Gradient(colors: [ink.deep.opacity(0.72), ink.middle.opacity(0.51), ink.milk.opacity(0.33)])
        petal.fill(foldLine, with: .linearGradient(underside, startPoint: stem, endPoint: lip))
        var sheen = Path()
        sheen.move(to: stem)
        sheen.addQuadCurve(to: lip, control: .init(x: 0.09, y: curl))
        sheen.addQuadCurve(to: stem, control: .init(x: 0.21, y: curl + 0.34))
        petal.fill(sheen, with: .color(ink.milk.opacity(0.47)))
        petal.stroke(cup, with: .color(ink.deep.opacity(0.46)), lineWidth: 0.55 / size)
    }

    private func leaf(_ ctx: inout GraphicsContext, center: CGPoint, rotation: Double, size: Double, opacity: Double) {
        var sheet = ctx
        sheet.translateBy(x: center.x, y: center.y)
        sheet.rotate(by: .radians(rotation))
        sheet.opacity = max(0, min(opacity, 1))
        let left = CGPoint(x: -size, y: 0)
        let right = CGPoint(x: size, y: 0)
        var blade = Path()
        blade.move(to: left)
        blade.addCurve(to: right, control1: CGPoint(x: -size * 0.59, y: -size * 0.69),
                       control2: CGPoint(x: size * 0.62, y: -size * 0.77))
        blade.addQuadCurve(to: left, control: CGPoint(x: size * 0.28, y: size * 0.75))
        let light = Gradient(colors: [ink.milk, ink.pale, ink.middle, ink.deep])
        sheet.fill(blade, with: .radialGradient(light,
                   center: CGPoint(x: -size * 0.24, y: -size * 0.46), startRadius: 0, endRadius: size * 1.04))
        var crease = Path()
        crease.move(to: left)
        crease.addQuadCurve(to: right, control: CGPoint(x: size * 0.14, y: -size * 0.36))
        crease.addQuadCurve(to: left, control: CGPoint(x: size * 0.28, y: size * 0.75))
        let under = Gradient(colors: [ink.middle, ink.deep, ink.middle.opacity(0.74)])
        sheet.fill(crease, with: .linearGradient(under, startPoint: left, endPoint: right))
        sheet.stroke(blade, with: .color(ink.deep.opacity(0.37)), lineWidth: 0.48)
        let drop = CGPoint(x: size * 0.36, y: -size * 0.24)
        sheet.fill(Path(ellipseIn: CGRect(x: drop.x - 1.65, y: drop.y - 1.65, width: 3.3, height: 3.3)),
                   with: .radialGradient(Gradient(colors: [ink.milk, ink.middle, ink.pale]),
                        center: .init(x: drop.x - 0.48, y: drop.y - 0.7), startRadius: 0, endRadius: 2.3))
    }

    private func waves(_ ctx: inout GraphicsContext, at p: CGPoint, age: Double) {
        for delay in [0.0, 0.21] {
            let t = (age - delay) / (1 - delay)
            guard t >= 0, t <= 1 else { continue }
            let r = 3 + 30 * (1 - pow(1 - t, 2))
            let ellipse = CGRect(x: p.x - r, y: p.y - r * 0.16, width: r * 2, height: r * 0.32)
            let opacity = sin(t * .pi)
            let wake = Gradient(colors: [ink.middle.opacity(0.56 * opacity), ink.middle.opacity(0.04),
                                         ink.deep.opacity(0.44 * opacity)])
            ctx.stroke(Path(ellipseIn: ellipse), with: .linearGradient(wake,
                       startPoint: .init(x: p.x - r, y: p.y), endPoint: .init(x: p.x + r, y: p.y)),
                       lineWidth: 1.2 - 0.72 * t)
        }
    }
}
