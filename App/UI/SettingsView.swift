import SwiftUI

struct SettingsView: View {
    @Bindable var model: AppModel
    @State private var clearConfirmation = false
    @State private var resetConfirmation = false
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        Form {
            Section {
                Picker("外观", selection: $model.preferences.appearance) {
                    Text("跟随系统").tag(AppAppearance.system)
                    Text("浅色").tag(AppAppearance.light)
                    Text("深色").tag(AppAppearance.dark)
                }.accessibilityIdentifier("settings.appearance")
                Toggle("轻触反馈", isOn: $model.preferences.hapticsEnabled).accessibilityIdentifier("settings.haptics")
            } header: { Text("按自己的方式") } footer: { Text("轻触反馈仅出现在练习开始、换步和结束时。没有音效，也没有呼吸节拍。").foregroundStyle(PaperPalette(scheme).secondary) }
            Section("安静地看见") {
                Button { model.sheet = .widgetGuide } label: { Label("锁屏小组件", systemImage: "lock.rectangle") }.accessibilityIdentifier("settings.widgetGuide")
                Button { model.sheet = .companion } label: { Label("8 小时陪伴", systemImage: "circle.dotted") }.accessibilityIdentifier("settings.companion")
            }
            Section("了解此刻") {
                Button { model.sheet = .evidence } label: { Label("练习依据与边界", systemImage: "books.vertical") }.accessibilityIdentifier("settings.evidence")
                Button { model.sheet = .privacy } label: { Label("隐私与本地数据", systemImage: "hand.raised") }.accessibilityIdentifier("settings.privacy")
                Button { model.sheet = .history } label: { Label("练习记录", systemImage: "clock") }.accessibilityIdentifier("settings.history")
            }
            Section {
                Button("清空练习记录", role: .destructive) { clearConfirmation = true }.accessibilityIdentifier("settings.clearHistory")
                Button("还原所有设置与数据", role: .destructive) { resetConfirmation = true }.accessibilityIdentifier("settings.reset")
            } footer: { Text("此刻正念\n没有连续打卡，没有需要追赶的进度。").foregroundStyle(PaperPalette(scheme).secondary) }
        }.scrollContentBackground(.hidden).background(PaperPalette(scheme).ground)
            .navigationTitle("设置")
            .confirmationDialog("清空这台设备上的练习记录？收藏和设置会保留。", isPresented: $clearConfirmation, titleVisibility: .visible) {
                Button("清空记录", role: .destructive) { model.clearHistory() }
            }
            .confirmationDialog("删除本地记录与收藏，并还原设置？当前陪伴也将结束。", isPresented: $resetConfirmation, titleVisibility: .visible) {
                Button("还原全部", role: .destructive) { model.reset() }
            }
    }
}

struct HistoryView: View {
    @Environment(\.colorScheme) private var scheme
    @Bindable var model: AppModel
    var body: some View {
        List {
            if model.records.isEmpty {
                ContentUnavailableView("留一点位置给此刻", systemImage: "leaf", description: Text("每一次回来，都会在这里留下一笔。不必积攒，也不用补上。").foregroundStyle(PaperPalette(scheme).secondary))
            } else {
                Section { ForEach(model.records) { RecordRow(record: $0, catalog: model.catalog) } }
                footer: { Text("仅保留这台设备上最近 100 次记录。提前结束同样会留下记录。").foregroundStyle(PaperPalette(scheme).secondary) }
            }
        }.navigationTitle("练习记录").navigationBarTitleDisplayMode(.inline)
    }
}

struct RecordRow: View {
    @Environment(\.colorScheme) private var scheme
    let record: PracticeRecord
    let catalog: PracticeCatalog
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: catalog.practice(id: record.practiceID)?.family.symbol ?? "leaf").frame(width: 24).foregroundStyle(PaperPalette(scheme).secondary)
            VStack(alignment: .leading, spacing: 5) {
                Text(catalog.practice(id: record.practiceID)?.title ?? "一刻练习").font(.body)
                Text(record.date, format: .dateTime.month().day().hour().minute()).font(.caption).foregroundStyle(PaperPalette(scheme).secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 5) {
                Text("\(record.durationSeconds) 秒").font(.subheadline)
                Text(record.completed ? "完整停留" : "停留片刻").font(.caption).foregroundStyle(PaperPalette(scheme).secondary)
            }
        }.padding(.vertical, 8).accessibilityElement(children: .combine)
    }
}
