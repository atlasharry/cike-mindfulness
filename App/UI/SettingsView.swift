import SwiftUI

struct SettingsView: View {
    @Bindable var model: AppModel
    @State private var clearConfirmation = false
    @State private var resetConfirmation = false
    @Environment(\.colorScheme) private var scheme
    private var palette: PaperPalette { PaperPalette(scheme) }
    var body: some View {
        Form {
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
            } header: { Text("触感") } footer: { Text("打开练习时，轻轻回应一下。") }
            Section {
                Toggle("呼吸节奏触感", isOn: $model.preferences.breathingHapticsEnabled)
                    .accessibilityIdentifier("settings.breathingHaptics")
            } footer: {
                Text("仅在呼吸练习中，随画面轻轻起落。不必跟随节奏呼吸，随时可以关闭。")
            }
            Section {
                Button { model.sheet = .companion } label: {
                    settingsLink("锁屏上的一句话", symbol: "lock.rectangle")
                }.accessibilityIdentifier("settings.companion")
            } header: { Text("日常陪伴") } footer: { Text("小组件与安静陪伴，都在这里设置。") }
            Section("了解此刻") {
                Button { model.sheet = .evidence } label: { settingsLink("练习依据与边界", symbol: "books.vertical") }
                    .accessibilityIdentifier("settings.evidence")
                Button { model.sheet = .privacy } label: { settingsLink("隐私与本地数据", symbol: "hand.raised") }
                    .accessibilityIdentifier("settings.privacy")
                Button { model.sheet = .history } label: { settingsLink("最近打开", symbol: "clock.arrow.circlepath") }
                    .accessibilityIdentifier("settings.history")
            }
            Section {
                Button("清空最近打开", role: .destructive) { clearConfirmation = true }
                    .frame(minHeight: 44).accessibilityIdentifier("settings.clearHistory")
                    .disabled(model.records.isEmpty)
                Button("还原所有设置与数据", role: .destructive) { resetConfirmation = true }
                    .frame(minHeight: 44).accessibilityIdentifier("settings.reset")
            } footer: { Text("收藏和最近打开只保存在这台设备上。") }
        }
        .foregroundStyle(palette.ink)
        .scrollContentBackground(.hidden).background(palette.ground)
        .navigationTitle("设置")
        .confirmationDialog("清空这台设备上的最近打开记录？收藏和设置会保留。", isPresented: $clearConfirmation, titleVisibility: .visible) {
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
    @Bindable var model: AppModel
    var body: some View {
        List {
            if model.records.isEmpty {
                ContentUnavailableView {
                    Label("用过的练习，会留在这里", systemImage: "clock.arrow.circlepath")
                } description: {
                } actions: {
                    Button("看看练习") {
                        model.selectedTab = 1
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
                            } label: { RecordRow(record: record, practice: practice) }
                            .disabled(practice == nil)
                            .accessibilityIdentifier("history.open.\(record.id.uuidString)")
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) { model.removeRecord(record.id) } label: {
                                Label("删除记录", systemImage: "trash")
                            }
                            .accessibilityIdentifier("history.delete.\(record.id.uuidString)")
                        }
                    }
                } footer: {
                    Text("这里只记下打开过的练习，方便再找回来。最近的 100 条保存在这台设备上。")
                }
            }
        }
        .scrollContentBackground(.hidden).background(PaperPalette(scheme).ground)
        .navigationTitle("最近打开").navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("history.content")
    }
}

struct RecordRow: View {
    @Environment(\.colorScheme) private var scheme
    let record: PracticeRecord
    let practice: Practice?
    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            Image(systemName: practice?.family.symbol ?? "circle")
                .frame(width: 24).foregroundStyle(PaperPalette(scheme).accent).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(practice?.title ?? "练习暂时不可用")
                    .font(.body).foregroundStyle(PaperPalette(scheme).ink)
                Text(record.date, format: .dateTime.year().month().day().hour().minute())
                    .font(.subheadline).foregroundStyle(PaperPalette(scheme).secondary)
            }
            Spacer(minLength: 0)
            if practice != nil {
                Image(systemName: "chevron.right").font(.caption.weight(.medium))
                    .foregroundStyle(PaperPalette(scheme).secondary).accessibilityHidden(true)
            }
        }.padding(.vertical, 8).frame(minHeight: 44).accessibilityElement(children: .combine)
    }
}
