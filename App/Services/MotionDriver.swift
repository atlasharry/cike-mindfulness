import Foundation
import SwiftUI

/// Accumulated foreground animation time, measured by monotonic system uptime.
/// A renderer can sample this clock from TimelineView or a display callback.
struct MotionDriver {
    private var accumulated: TimeInterval = 0
    private var startedAt: TimeInterval?
    var isRunning: Bool { startedAt != nil }

    mutating func setRunning(_ running: Bool, at uptime: TimeInterval = ProcessInfo.processInfo.systemUptime) {
        if running {
            if startedAt == nil { startedAt = uptime }
        } else if startedAt != nil {
            accumulated = time(at: uptime)
            startedAt = nil
        }
    }

    func time(at uptime: TimeInterval = ProcessInfo.processInfo.systemUptime) -> TimeInterval {
        accumulated + (startedAt.map { max(0, uptime - $0) } ?? 0)
    }
}

/// A reusable 30 Hz time source for decorative Canvas or shader content.
/// Rendering remains static when hidden, explicitly paused, inactive, or Reduce Motion is on.
struct MotionTimeline<Content: View>: View {
    var animated = true
    var frameInterval: TimeInterval = 1.0 / 30
    @ViewBuilder let content: (TimeInterval) -> Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var clock = MotionDriver()
    @State private var visible = false

    private var permitted: Bool { animated && !reduceMotion && scenePhase == .active }

    var body: some View {
        TimelineView(.animation(minimumInterval: max(1.0 / 60, frameInterval), paused: !clock.isRunning)) { _ in
            // TimelineView schedules frames; wall-clock Date is never the animation clock.
            content(clock.time())
        }
        .onAppear {
            visible = true
            clock.setRunning(permitted)
        }
        .onChange(of: permitted) { _, value in
            clock.setRunning(visible && value)
        }
        .onDisappear {
            visible = false
            clock.setRunning(false)
        }
    }
}
