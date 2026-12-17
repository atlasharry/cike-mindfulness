import SwiftUI

struct SoundscapeButton: View {
    let model: AppModel
    var body: some View {
        @Bindable var sound = model.soundscape
        RoundAction(symbol: sound.selection?.symbol ?? "waveform",
                    title: "自然声", filled: sound.selection != nil) {
            model.feedback(.selection)
            sound.isChoosing = true
        }
        .accessibilityValue(sound.selection?.title ?? "已关闭")
        .accessibilityIdentifier("sound.choose")
        .sheet(isPresented: $sound.isChoosing) {
            SoundscapeMixer(model: model, sound: sound)
                .presentationDragIndicator(.visible)
                .presentationDetents([.medium, .large])
                .preferredColorScheme(model.colorScheme)
        }
    }
}

private struct SoundscapeMixer: View {
    let model: AppModel
    @Bindable var sound: Soundscape
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        let palette = PaperPalette(scheme, tone)
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    Text("自然声").font(.reading(26)).accessibilityAddTraits(.isHeader)
                    Spacer()
                    RoundAction(symbol: "xmark", title: "关闭面板") { dismiss() }
                        .accessibilityIdentifier("sound.done")
                }
                SoundChoices(selected: sound.selection, prefix: "sound") { value in
                    model.feedback(.selection)
                    sound.choose(value)
                }
                LevelControl(level: $sound.volume)
                    .disabled(sound.selection == nil)
                Text(sound.failed ? "声音暂时无法播放。检查音频输出后，可以再试一次。" :
                        sound.loading ? "正在准备声音…" : "可以和朗读一起听。离开练习或切到后台，声音就会停下。")
                    .font(.subheadline).foregroundStyle(palette.secondary)
                    .lineSpacing(5).fixedSize(horizontal: false, vertical: true)
            }.padding(24)
        }
        .tint(palette.accent)
        .foregroundStyle(palette.ink)
        .background(palette.ground)
    }
}

struct LevelControl: View {
    @Binding var level: Float
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    var body: some View {
        HStack(spacing: 13) {
            Image(systemName: "speaker.fill").font(.system(size: 16)).accessibilityHidden(true)
            Slider(value: $level, in: 0...1)
                .accessibilityLabel("自然声音量").accessibilityIdentifier("sound.volume")
            Image(systemName: "speaker.wave.3.fill").font(.system(size: 18)).accessibilityHidden(true)
        }
        .foregroundStyle(PaperPalette(scheme, tone).secondary)
        .frame(minHeight: 44)
    }
}

struct SoundChoices: View {
    let selected: Ambience?
    let prefix: String
    let select: (Ambience?) -> Void
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.animateInteractions) private var animate
    private var paper: PaperPalette { PaperPalette(scheme, tone) }

    var body: some View {
        Group {
            if type >= .xxLarge {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 135))], spacing: 14) { choices }
            } else {
                HStack(alignment: .top, spacing: 4) { choices }
            }
        }
        .animation(animate && !reduce ? InteractionMotion.selection : nil, value: selected)
    }

    @ViewBuilder private var choices: some View {
        ForEach([nil] + Ambience.allCases.map(Optional.some), id: \.self) { item in
            let isOn = selected == item
            Button { select(item) } label: {
                VStack(spacing: 10) {
                    Image(systemName: item?.symbol ?? "speaker.slash")
                        .font(.system(size: 21, weight: .light))
                        .foregroundStyle(isOn ? paper.ink : paper.secondary)
                        .frame(minHeight: 27)
                        .accessibilityHidden(true)
                    Text(item?.title ?? "安静")
                        .font(.subheadline.weight(isOn ? .medium : .regular))
                        .foregroundStyle(isOn ? paper.ink : paper.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Capsule().fill(isOn ? paper.accent : .clear)
                        .frame(width: 16, height: 1.5)
                }
                .padding(.top, 5)
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(FastPressStyle(pressedScale: 0.90))
            .accessibilityAddTraits(isOn ? .isSelected : [])
            .accessibilityIdentifier("\(prefix).\(item?.rawValue ?? "silent")")
        }
    }
}
