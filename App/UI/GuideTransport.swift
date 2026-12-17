import SwiftUI

struct GuideTransport: View {
    let guidance: Guidance
    let playing: Bool
    let motion: Bool
    let select: (Int) -> Void
    let toggleVoice: () -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) {
                previous.fixedSize()
                Spacer(minLength: 0)
                listen.fixedSize()
                Spacer(minLength: 0)
                next.fixedSize()
            }
            VStack(spacing: 10) {
                listen.fixedSize()
                HStack(spacing: 12) { previous.fixedSize(); Spacer(minLength: 0); next.fixedSize() }
            }
            // A narrow screen at accessibility sizes needs the whole line
            // for each action. Never break a three-character action label.
            VStack(spacing: 12) {
                listen
                previous.fixedSize()
                next.fixedSize()
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var previous: some View {
        Button { select(guidance.index - 1) } label: {
            HStack(spacing: 5) {
                Image(systemName: "chevron.left").font(.footnote.weight(.medium))
                if typeSize.isAccessibilitySize { Text("上一句") }
            }.font(.subheadline).frame(minWidth: 58, minHeight: 46)
        }
        .buttonStyle(FastPressStyle())
        .foregroundStyle(PaperPalette(scheme, tone).secondary)
        .disabled(guidance.isFirst)
        .accessibilityLabel("上一句")
        .accessibilityIdentifier("session.previous")
    }

    private var next: some View {
        Button { select(guidance.isLast ? 0 : guidance.index + 1) } label: {
            HStack(spacing: 5) {
                if typeSize.isAccessibilitySize { Text(guidance.isLast ? "从头读" : "下一句") }
                Image(systemName: guidance.isLast ? "arrow.counterclockwise" : "chevron.right")
                    .font(.footnote.weight(.medium))
            }.font(.subheadline.weight(.medium)).frame(minWidth: 58, minHeight: 46)
        }
        .buttonStyle(FastPressStyle())
        .foregroundStyle(PaperPalette(scheme, tone).accent)
        .accessibilityLabel(guidance.isLast ? "从头读" : "下一句")
        .accessibilityIdentifier("session.next")
    }

    private var listen: some View {
        Button(action: toggleVoice) {
            HStack(spacing: 8) {
                if !typeSize.isAccessibilitySize {
                    Image(systemName: playing ? "stop.fill" : "headphones")
                        .font(.footnote)
                        .contentTransition(motion ? .symbolEffect(.replace) : .identity)
                        .accessibilityHidden(true)
                }
                Text(playing ? "停止朗读" : guidance.isLast ? "听这句" : "听引导")
                    .font(.subheadline.weight(.medium))
            }
            .frame(minWidth: 90, minHeight: 46)
            .foregroundStyle(PaperPalette(scheme, tone).accent)
            .contentTransition(motion ? .opacity : .identity)
        }
        .buttonStyle(FastPressStyle())
        .accessibilityHint(playing ? "停止后保留当前文字" : guidance.isLast ?
                           "朗读这句。想从头开始，可先轻点从头读" : "从当前一句开始朗读，句间会停一会儿")
        .accessibilityIdentifier("session.listen")
    }
}

/// Only an intentional horizontal swipe on the prose changes a cue. Keep
/// unambiguous previous/next buttons for one-handed and VoiceOver use.
struct CueReader: View {
    let guidance: Guidance
    let motion: Bool
    let select: (Int) -> Void
    @GestureState private var drag: CGFloat = 0
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        InvitationText(anchor: guidance.current.text, support: guidance.current.support,
                       anchorID: "session.anchor", supportID: "session.support")
            .padding(.horizontal, 24)
            .frame(minHeight: typeSize.isAccessibilitySize ? nil : 120)
            .id(guidance.index)
            .transition(motion ? InteractionMotion.replacingText : .identity)
            .offset(x: drag)
            .animation(motion ? InteractionMotion.press : nil, value: drag)
            .contentShape(Rectangle())
            .simultaneousGesture(swipe)
    }

    private var swipe: some Gesture {
        DragGesture(minimumDistance: 24)
            .updating($drag) { value, state, _ in
                let offset = value.translation
                guard motion, abs(offset.width) > abs(offset.height) * 1.5 else { return }
                let bounded = offset.width > 0 ? guidance.isFirst : guidance.isLast
                state = max(-30, min(30, offset.width * (bounded ? 0.08 : 0.26)))
            }
            .onEnded { value in
                let offset = value.translation
                guard abs(offset.width) > max(42, abs(offset.height) * 1.5) else { return }
                select(guidance.index + (offset.width < 0 ? 1 : -1))
            }
    }
}
