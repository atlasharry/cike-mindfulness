import SwiftUI

struct SettingsView: View {
    @Bindable var model: AppModel
    @State private var clearConfirmation = false
    @State private var clearTimeConfirmation = false
    @State private var preview = SpokenGuide()
    @State private var resetConfirmation = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    private var palette: PaperPalette { PaperPalette(scheme, tone) }
    var body: some View {
        Form {
            Section {
                Picker("引导声音", selection: $model.preferences.guideVoice) {
                    ForEach(GuideVoice.allCases, id: \.self) { voice in
                        Text(voice.title).tag(voice)
                    }
                }
                .accessibilityIdentifier("settings.guideVoice")
                .onChange(of: model.preferences.guideVoice) { _, _ in preview.stop() }
                Button {
                    if preview.isPlaying { preview.stop() } else { preview.preview(model.preferences.guideVoice) }
                } label: {
                    Label(preview.isPlaying ? "停止试听" : "试听这段声音",
                          systemImage: preview.isPlaying ? "stop.fill" : "play.fill")
                        .frame(minHeight: 44).foregroundStyle(palette.accent)
                }
                .accessibilityIdentifier("settings.previewVoice")
                if let error = preview.errorMessage {
                    Text(error).font(.footnote).foregroundStyle(palette.secondary)
                }
            } footer: {
                Text("内置女声和男声由语音模型制作，随应用离线播放。练习时点「听引导」才会出声。")
            }
            Section {
                HStack {
                    Text("练习时长")
                    Spacer()
                    LengthMenu(model: model, identifier: "settings.duration")
                }
                if model.preferences.practiceLength != .free {
                    Picker("时间的样子", selection: $model.preferences.timePicture) {
                        ForEach(TimePicture.allCases, id: \.self) { style in
                            Text(style.title).tag(style)
                        }
                    }
                }
            } footer: {
                Text(model.preferences.practiceLength == .free ? "由你决定什么时候离开。" :
                     model.preferences.timePicture.detail)
            }
            Section {
                Picker("外观", selection: $model.preferences.appearance) {
                    Text("跟随系统").tag(AppAppearance.system)
                    Text("浅色").tag(AppAppearance.light)
                    Text("深色").tag(AppAppearance.dark)
                }.accessibilityIdentifier("settings.appearance")
                Toggle("光影流动", isOn: $model.preferences.motionEnabled)
                    .accessibilityIdentifier("settings.motion")
            } header: { Text("画面") } footer: {
                Text("关闭后，光影会静静停留。系统的「减少动态效果」也会让画面保持静止。")
            }
            Section {
                Toggle("轻触反馈", isOn: $model.preferences.hapticsEnabled)
                    .accessibilityIdentifier("settings.haptics")
                if model.preferences.hapticsEnabled {
                    Picker("画面触感", selection: $model.preferences.touchStrength) {
                        ForEach(TouchStrength.allCases, id: \.self) { strength in
                            Text(strength.title).tag(strength)
                        }
                    }
                    .accessibilityHint("选择时可感受按下的力度")
                    .accessibilityIdentifier("settings.touchStrength")
                    .onChange(of: model.preferences.touchStrength) { _, choice in
                        if model.preferences.hapticsEnabled && model.selectedTab == 2 && model.presentation.current == nil {
                            SurfaceHaptics.preview(choice)
                        }
                    }
                }
            } header: { Text("触感") } footer: {
                Text(model.preferences.hapticsEnabled
                     ? "选一个力度试试。按住画面慢慢滑动，手指停下，触感也会渐渐停下。"
                     : "触碰画面和操作按钮时保持安静。")
            }
            Section {
                Toggle("呼吸节奏触感", isOn: $model.preferences.breathingHapticsEnabled)
                    .accessibilityIdentifier("settings.breathingHaptics")
            } footer: {
                Text("随呼吸画面的花瓣轻轻起落。按自己的节奏呼吸就好。画面静止时，节奏触感也会停止。")
            }
            Section {
                Toggle("锁屏上显示「回到正念」", isOn: Binding(get: {
                    model.preferences.quickReturnEnabled
                }, set: model.setQuickReturn))
                .accessibilityIdentifier("settings.quickReturn")
                Button { model.sheet = .companion } label: {
                    settingsLink("锁屏上的入口", symbol: "lock.rectangle")
                }.accessibilityIdentifier("settings.companion")
            } header: { Text("日常陪伴") } footer: { Text("可开关「回到正念」入口，也可以设置想留在锁屏上的练习。") }
            Section("了解此刻") {
                Button { model.sheet = .evidence } label: { settingsLink("练习依据与边界", symbol: "books.vertical") }
                    .accessibilityIdentifier("settings.evidence")
                Button { model.sheet = .privacy } label: { settingsLink("隐私与本地数据", symbol: "hand.raised") }
                    .accessibilityIdentifier("settings.privacy")
                Button { model.sheet = .history } label: { settingsLink("最近打开", symbol: "clock.arrow.circlepath") }
                    .accessibilityIdentifier("settings.history")
            }
            Section {
                Toggle("记录停留时间", isOn: $model.preferences.recordTime)
                    .accessibilityIdentifier("settings.recordTime")
                Button("清空停留记录", role: .destructive) { clearTimeConfirmation = true }
                    .frame(minHeight: 44).accessibilityIdentifier("settings.clearVisits")
                    .disabled(model.journal.visits.isEmpty)
            } header: { Text("我的记录") } footer: {
                Text("按实际停留的时间记录练习和静坐，暂停和后台时间会扣除。关闭后保留已有记录。")
            }
            Section {
                Button("清空最近打开", role: .destructive) { clearConfirmation = true }
                    .frame(minHeight: 44).accessibilityIdentifier("settings.clearHistory")
                    .disabled(model.records.isEmpty)
                Button("还原所有设置与数据", role: .destructive) { resetConfirmation = true }
                    .frame(minHeight: 44).accessibilityIdentifier("settings.reset")
            } footer: { Text("停留记录、收藏和最近打开只保存在这台设备上。") }
        }
        .foregroundStyle(palette.ink)
        .scrollContentBackground(.hidden).background(palette.ground)
        .navigationTitle("设置")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .onDisappear { preview.stop() }
        .onChange(of: model.selectedTab) { _, _ in preview.stop() }
        .onChange(of: model.presentation.current) { _, _ in preview.stop() }
        .onChange(of: model.resetRevision) { _, _ in preview.stop() }
        .confirmationDialog("清空这台设备上的停留时间与最近打开？收藏和设置会保留。", isPresented: $clearTimeConfirmation, titleVisibility: .visible) {
            Button("清空停留记录", role: .destructive) { model.clearVisits() }
            Button("取消", role: .cancel) {}
        }
        .confirmationDialog("只清空最近打开的列表？停留时间、收藏和设置会保留。", isPresented: $clearConfirmation, titleVisibility: .visible) {
            Button("清空记录", role: .destructive) { model.clearHistory() }
            Button("取消", role: .cancel) { }
        }
        .confirmationDialog("删除本地记录与收藏，并还原设置？当前陪伴也将结束。", isPresented: $resetConfirmation, titleVisibility: .visible) {
            Button("还原全部", role: .destructive) { model.reset() }
            Button("取消", role: .cancel) { }
        }
    }

    private func settingsLink(_ title: String, symbol: String) -> some View {
        HStack {
            Label(title, systemImage: symbol).foregroundStyle(palette.ink)
            Spacer(minLength: 12)
            Image(systemName: "chevron.right").font(.caption.weight(.medium))
                .foregroundStyle(palette.secondary).accessibilityHidden(true)
        }.frame(minHeight: 44)
    }
}

struct HistoryView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    @Bindable var model: AppModel
    var body: some View {
        List {
            if model.records.isEmpty {
                ContentUnavailableView {
                    Label("用过的练习，会留在这里", systemImage: "clock.arrow.circlepath")
                } description: {
                } actions: {
                    Button("看看练习") {
                        model.browseAll()
                        model.sheet = nil
                    }
                    .buttonStyle(FastPressStyle(surface: .tinted))
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("history.browse")
                }
                .listRowBackground(Color.clear)
            } else {
                Section {
                    ForEach(model.records) { record in
                        let practice = model.catalog.routablePractice(id: record.practiceID)
                        HStack {
                            Button {
                                if let practice { model.start(practice) }
                            } label: { RecordRow(record: record, practice: practice, measured: model.journal.visits.first { $0.id == record.id }) }
                            .disabled(practice == nil)
                            .accessibilityIdentifier("history.open.\(record.id.uuidString)")
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) { model.removeRecord(record.id) } label: {
                                Label("从列表移除", systemImage: "trash")
                            }
                            .accessibilityIdentifier("history.delete.\(record.id.uuidString)")
                        }
                    }
                } footer: {
                    Text("这里保留最近打开的 100 条练习。移除列表中的一项不会改变「我的」里的停留时间。")
                }
            }
        }
        .scrollContentBackground(.hidden).background(PaperPalette(scheme, tone).ground)
        .navigationTitle("最近打开").navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("history.content")
    }
}

struct RecordRow: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    let record: PracticeRecord
    let practice: Practice?
    let measured: JournalVisit?
    private var timeLabel: String {
        let d = record.date
        let when = journalDate(d, year: true) + " " + clockTime(d)
        if let measured { return when + " 开始 · 停留 " + JournalReport.length(measured.duration) }
        return when + " 打开 · 未记录时长"
    }
    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            if let practice {
                FormStill(family: practice.family)
                    .frame(width: 38, height: 38).accessibilityHidden(true)
            } else {
                TideMark().frame(width: 28, height: 28).foregroundStyle(PaperPalette(scheme, tone).secondary)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(practice?.title ?? "练习暂时不可用")
                    .font(.reading(18, relativeTo: .body)).foregroundStyle(PaperPalette(scheme, tone).ink)
                Text(timeLabel)
                    .font(.subheadline).foregroundStyle(PaperPalette(scheme, tone).secondary)
            }
            Spacer(minLength: 0)
            if practice != nil {
                Image(systemName: "chevron.right").font(.caption.weight(.medium))
                    .foregroundStyle(PaperPalette(scheme, tone).secondary).accessibilityHidden(true)
            }
        }.padding(.vertical, 8).frame(minHeight: 44).accessibilityElement(children: .combine)
    }
}
