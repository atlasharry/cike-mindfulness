import SwiftUI
import UIKit

/// One foreground clock feeds geometry, the press response and optional
/// breath phases. It is independent of the practice timer and of reading.
struct PresenceField: View {
    enum Pause { case began, released, cancelled }

    let scene: ReliefFrame.Scene
    let animated: Bool
    let interactive: Bool
    let haptics: TouchStrength?
    var practice = false
    var startPhase = 0.0
    var reaction = 0
    var turn: ((Int) -> Void)?
    var holdChanged: ((Pause) -> Void)?
    var tap: (() -> Void)?
    var onBreathPhase: ((Bool) -> Void)?
    var handTakesPriority: (() -> Void)?
    var label = "轻触光影"

    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.scenePhase) private var activity
    @Environment(\.colorScheme) private var scheme
    @Environment(\.modelPoses) private var poses
    @State private var orbit = Orbit()
    @State private var clock = MotionDriver()
    @State private var visible = false
    @State private var wake = 0.0
    @State private var contact = SurfaceContact()
    @State private var touch: SurfaceGesture?
    @State private var stillPoint: CGPoint?
    @State private var dwell: Task<Void, Never>?
    @State private var tactile = SurfaceHaptics()
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled

    private var moves: Bool { animated && !reduce && activity == .active }
    private var available: Bool { interactive && visible && activity == .active }
    private var interval: Double {
        if lowPower { return 1.0 / 30 }
        return practice || contact.touching ? 1.0 / 60 : 1.0 / 30
    }
    private var rotationEnabled: Bool { scene != .stillWater && scene != .rain }

    private var hint: String {
        if turn != nil { return "向任意方向拖动可以旋转，松开会留在原来的角度。换练习请用换一个按钮" }
        if scene.rawValue >= ReliefFrame.Scene.stillWater.rawValue {
            return "轻点两下收起或显示操作，按住后可以在画面上移动手指"
        }
        if !animated || reduce { return "轻点两下，感受指尖的接触" }
        return "轻点两下，感受触碰。也可以按住并移动手指"
    }

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            TimelineView(.animation(minimumInterval: interval, paused: !clock.isRunning)) { _ in
                let t = clock.time()
                let breath = PresenceRhythm.breath(at: t)
                ReliefSurface(frame: picture(t))
                    .onChange(of: breath.halfCycle) { previous, _ in
                        guard scene == .breath, moves, available, !contact.touching,
                              t - wake >= PresenceRhythm.wakeDuration,
                              breath.beginsHapticPhase(after: previous) else { return }
                        onBreathPhase?(breath.isOpening)
                    }
            }
            .allowsHitTesting(false)
            .overlay {
                ContactSurface(circular: practice, track: { point, first in
                    handle(point, first: first, in: size)
                }, finish: { cancelled in
                    finish(cancelled: cancelled)
                })
                .allowsHitTesting(available)
                .accessibilityHidden(true)
            }
        }
        .clipped()
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(label)
        .accessibilityHint(hint)
        .accessibilityAction { activate() }
        .accessibilityActions {
            if let holdChanged {
                Button("在这里停一停") {
                    holdChanged(.began)
                    activate()
                    holdChanged(.released)
                }
            }
            if rotationEnabled {
                Button("还原正面") {
                    orbit = Orbit()
                    poses?[scene] = Orbit.identity
                }
            }
            if let turn {
                Button("上一个练习") { turn(-1) }
                Button("下一个练习") { turn(1) }
            }
        }
        .onAppear {
            visible = true
            orbit = Orbit(poses?[scene] ?? Orbit.identity)
            setRunning(moves)
        }
        .onDisappear { visible = false; setRunning(false) }
        .onChange(of: moves) { _, state in setRunning(state && visible) }
        .onChange(of: available) { _, enabled in
            if !enabled { clear() }
            else if let previous = poses?[scene] { orbit = Orbit(previous) }
        }
        .onChange(of: haptics) { _, on in if on == nil { tactile.stop() } }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        .onChange(of: reaction) { _, _ in
            if moves && available && !contact.touching {
                contact.pulse(at: .zero, time: clock.time(), energy: 0.38)
            }
        }
    }

    private func picture(_ time: Double) -> ReliefFrame {
        let sample = contact.sample(at: time)
        var result = ReliefFrame(scene: scene, seconds: time + startPhase, night: scheme == .dark)
        result.rotation = orbit.orientation(at: ProcessInfo.processInfo.systemUptime)
        if moves {
            result.focus = sample.position
            result.pressure = sample.pressure
            result.pull = sample.drag
            result.speed = sample.speed
            result.light = sample.light
            result.origin = contact.ripple
            result.waveAge = contact.age(at: time)
            result.waveStrength = contact.energy
        } else if let stillPoint {
            result.focus = stillPoint
            result.light = 0.69
        }
        return result
    }

    private func setRunning(_ active: Bool) {
        clock.setRunning(active)
        if active { wake = clock.time() }
        else { clear() }
    }

    private func clear() {
        dwell?.cancel()
        dwell = nil
        if touch?.held == true { holdChanged?(.cancelled) }
        if touch != nil {
            orbit.release(at: ProcessInfo.processInfo.systemUptime, coasting: false)
            poses?[scene] = orbit.resting
        }
        touch = nil
        contact = SurfaceContact()
        stillPoint = nil
        tactile.stop()
    }

    private func normalized(_ point: CGPoint, in size: CGSize) -> CGPoint {
        let unit = 300 / max(1, min(size.width, size.height))
        let x = (point.x - size.width/2) * unit
        let y = (point.y - size.height/2) * unit
        let factor = min(1, 145 / max(1, hypot(x,y)))
        return CGPoint(x: x * factor, y: y * factor)
    }

    private func handle(_ location: CGPoint, first: Bool, in size: CGSize) {
        guard available else { return }
        let p = normalized(location, in: size)
        let time = clock.time()
        if first {
            dwell?.cancel()
            touch = SurfaceGesture(at: location)
            if rotationEnabled { orbit.begin(location, at: ProcessInfo.processInfo.systemUptime) }
            if moves { contact.begin(p, at: time) } else { stillPoint = p }
            handTakesPriority?()
            if let haptics { tactile.begin(p, scene: scene, strength: haptics, motion: moves) }
            dwell = Task { @MainActor in
                do { try await Task.sleep(for: .seconds(SurfaceGesture.dwell)) } catch { return }
                guard !Task.isCancelled, available, touch?.beginPause() == true else { return }
                if haptics != nil && moves { tactile.rest() }
                holdChanged?(.began)
            }
        } else if touch != nil {
            touch?.move(to: location)
            if moves { contact.move(p, at: time) }
            if rotationEnabled {
                orbit.move(location, at: ProcessInfo.processInfo.systemUptime, diameter: min(size.width, size.height))
            }
            if moves && haptics != nil { tactile.glide(p) }
        }
    }

    private func finish(cancelled: Bool) {
        dwell?.cancel()
        dwell = nil
        guard let gesture = touch else { return }
        touch = nil
        stillPoint = nil
        let time = clock.time()
        if rotationEnabled {
            orbit.release(at: ProcessInfo.processInfo.systemUptime, coasting: moves && !cancelled && available)
            poses?[scene] = orbit.resting
        }
        if !available || cancelled {
            tactile.cancelContact()
            contact.lift(at: time, cancelled: true)
            if gesture.held { holdChanged?(.cancelled) }
            return
        }
        contact.lift(at: time, cancelled: false)
        handTakesPriority?()
        if haptics != nil { tactile.lift() }
        if gesture.held { holdChanged?(.released) }
        if gesture.result == .tap || scene == .breath { tap?() }
    }

    private func activate() {
        guard available else { return }
        handTakesPriority?()
        if let haptics { tactile.begin(.zero, scene: scene, strength: haptics, motion: false) }
        if moves { contact.pulse(at: .zero, time: clock.time(), energy: 0.91) }
        tap?()
    }
}
