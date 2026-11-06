import SwiftUI

struct PracticeView: View {
    @Bindable var model: AppModel
    let practice: Practice
    @State private var session: PracticeSession
    @State private var showSources = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize

    init(model: AppModel, practice: Practice) {
        self.model = model
        self.practice = practice
        _session = State(initialValue: PracticeSession(practice: practice))
    }
    private var palette: PaperPalette { PaperPalette(scheme) }
    var body: some View {
        NavigationStack {
            ScrollViewReader { reader in
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        if !typeSize.isAccessibilitySize {
                            ContourField(family: practice.family, animated: !session.paused && !session.finished)
                                .frame(height: 270).padding(.top, 8)
                        }
                        if session.finished {
                            Text("这一刻，已经在这里。")
                                .font(.system(.largeTitle, design: .serif)).fontWeight(.medium)
                                .accessibilityIdentifier("session.completed")
                            Text(practice.closing).font(.title3).lineSpacing(7).foregroundStyle(palette.secondary)
                            Text("可以带着这份觉察，继续手边的事。")
                                .font(.body).foregroundStyle(palette.secondary)
                        } else {
                            if typeSize.isAccessibilitySize {
                                instruction
                                progressMetadata
                            } else {
                                progressMetadata
                                instruction
                            }
                            Text(session.backgroundPause ? "刚才离开了页面。准备好时，再轻点继续。" : session.paused ? "停一会儿也可以。" : "无需跟随画面的节奏，按自己的方式感受。")
                                .font(.subheadline).foregroundStyle(palette.secondary).lineSpacing(5)
                        }
                    }
                    .id("session.readingStart")
                    .frame(maxWidth: 600, alignment: .leading)
                    .padding(.horizontal, 28).padding(.top, typeSize.isAccessibilitySize ? 16 : 0).padding(.bottom, 32)
                }
                .onChange(of: session.stepIndex) { _, _ in
                    if typeSize.isAccessibilitySize { reader.scrollTo("session.readingStart", anchor: .top) }
                }
                .onChange(of: session.finished) { _, finished in
                    if finished && typeSize.isAccessibilitySize { reader.scrollTo("session.readingStart", anchor: .top) }
                }
            }
            .background(palette.ground).foregroundStyle(palette.ink)
            .navigationTitle(practice.title).navigationBarTitleDisplayMode(.inline)
            .accessibilityIdentifier("session.title")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { close() } label: { Image(systemName: "xmark").frame(width: 44, height: 44) }
                        .accessibilityLabel("关闭练习").accessibilityIdentifier("session.close")
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button { model.toggleFavorite(practice.id) } label: {
                        Image(systemName: model.preferences.favoriteIDs.contains(practice.id) ? "bookmark.fill" : "bookmark").frame(width: 44, height: 44)
                    }.accessibilityLabel(model.preferences.favoriteIDs.contains(practice.id) ? "取消收藏" : "收藏练习")
                        .accessibilityValue(model.preferences.favoriteIDs.contains(practice.id) ? "已收藏" : "未收藏")
                        .accessibilityIdentifier("session.favorite")
                    Button {
                        session.pause()
                        showSources = true
                    } label: { Image(systemName: "info.circle").frame(width: 44, height: 44) }
                        .accessibilityLabel("练习说明与出处").accessibilityIdentifier("session.evidence")
                }
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 8) {
                    if session.finished {
                        PrimaryButton(title: typeSize.isAccessibilitySize ? "完成" : "回到生活里", symbol: "checkmark") { close() }
                            .accessibilityIdentifier("session.done")
                    } else {
                        PrimaryButton(title: typeSize.isAccessibilitySize ? (session.paused ? "继续" : "暂停") : (session.paused ? "继续这一刻" : "暂停一下"), symbol: session.paused ? "play" : "pause") {
                            if session.paused { session.resume() } else { session.pause() }
                            model.haptic()
                        }.accessibilityIdentifier("session.pause")
                        if !typeSize.isAccessibilitySize {
                            Button("到这里就好") { close() }.font(.subheadline).frame(minHeight: 44)
                                .accessibilityIdentifier("session.end")
                        }
                    }
                }.padding(.horizontal, 24).padding(.top, 12).padding(.bottom, 8).background(palette.ground)
            }
            .sheet(isPresented: $showSources) {
                NavigationStack {
                    PracticeSourcesView(practice: practice, catalog: model.catalog)
                        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("完成") { showSources = false }.accessibilityIdentifier("sheet.done") } }
                }
            }
            .onAppear { session.begin(); model.haptic() }
            .onDisappear { session.stop(model: model) }
            .onChange(of: scenePhase) { _, phase in if phase != .active { session.pause(background: true) } }
            .onChange(of: session.finished) { _, finished in if finished { session.stop(model: model); model.haptic() } }
            .onChange(of: session.stepIndex) { _, _ in model.haptic() }
        }.tint(palette.moss)
    }
    private var instruction: some View {
        Text(session.stepText)
            .font(.system(.title, design: .serif)).fontWeight(.medium)
            .lineSpacing(8).fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("session.instruction")
    }
    private var progressMetadata: some View {
        Group {
            HStack {
                Text(session.paused ? "已暂停" : "\(session.stepIndex + 1) / \(max(1, practice.steps.count))")
                Spacer()
                Text("\(max(0, practice.durationSeconds - Int(session.elapsed))) 秒")
            }.font(.subheadline).monospacedDigit().foregroundStyle(palette.secondary)
            ProgressView(value: session.elapsed, total: Double(max(1, practice.durationSeconds)))
                .tint(palette.moss).accessibilityLabel("已练习秒数")
                .accessibilityValue("\(Int(session.elapsed))")
                .accessibilityIdentifier("session.progress")
        }
    }
    private func close() { session.stop(model: model); dismiss() }
}
