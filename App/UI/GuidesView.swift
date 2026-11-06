import SwiftUI

struct CompanionView: View {
    @Bindable var model: AppModel
    @State private var busy = false
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                ContourField(family: .hands, animated: false).frame(height: 190)
                Text(model.companion.isActive ? "一句提醒，静静在场。" : "让一份觉察，陪你一会儿。")
                    .font(.system(.title, design: .serif)).fontWeight(.medium).accessibilityIdentifier("companion.introduction")
                Text(model.suggestion.invitation).font(.title3).foregroundStyle(PaperPalette(scheme).moss)
                Text("开启后，锁屏会显示一句练习邀请；支持灵动岛的设备会显示一个安静的符号，长按可展开提示。看见时，试着感受一下此刻，无需打开 App。")
                    .font(.body).lineSpacing(6).foregroundStyle(PaperPalette(scheme).secondary)
                if model.companion.isActive {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("陪伴已开启", systemImage: "checkmark.circle").font(.headline).accessibilityIdentifier("companion.status")
                        if let date = model.companion.endsAt { Text("将在 \(date.formatted(date: .omitted, time: .shortened)) 结束").foregroundStyle(PaperPalette(scheme).secondary) }
                    }
                    Button(role: .destructive) { perform { await model.companion.end() } } label: { Text("结束陪伴").frame(maxWidth: .infinity, minHeight: 48) }
                        .buttonStyle(.bordered).disabled(busy).accessibilityIdentifier("companion.end")
                } else {
                    PrimaryButton(title: busy ? "正在开启…" : "开启 8 小时陪伴", symbol: "circle.dotted") {
                        perform { await model.companion.start(practice: model.suggestion) }
                    }.disabled(busy || !model.companion.isSupported).accessibilityIdentifier("companion.start")
                    if !model.companion.isSupported {
                        Text("当前设备或系统设置未允许实时活动。你仍可以使用锁屏小组件，或直接开始练习。")
                            .font(.subheadline).foregroundStyle(PaperPalette(scheme).secondary).accessibilityIdentifier("companion.status")
                    }
                }
                if let error = model.companion.errorMessage {
                    Label(error, systemImage: "exclamationmark.circle").font(.subheadline).foregroundStyle(PaperPalette(scheme).secondary)
                        .accessibilityIdentifier("companion.error")
                }
                Divider()
                ReadingBlock(title: "到时间，就自然结束", text: "每次由你主动开启，最多持续 8 小时。不会自动续期，不会发出声音、弹窗或每小时通知。系统决定最终的显示位置与保留时长。")
                Button("查看锁屏小组件设置方法") { model.sheet = .widgetGuide }.frame(minHeight: 44)
            }.padding(24)
        }.background(PaperPalette(scheme).ground).navigationTitle("安静陪伴").navigationBarTitleDisplayMode(.inline)
            .task { await model.companion.refresh() }
    }
    private func perform(_ operation: @escaping @MainActor () async -> Void) {
        busy = true
        Task { await operation(); busy = false }
    }
}

struct WidgetGuideView: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Image(systemName: "lock.rectangle.stack").font(.system(.largeTitle)).foregroundStyle(PaperPalette(scheme).moss).padding(.top, 16)
                Text("每次点亮屏幕，\n都有一个回来的入口。")
                    .font(.system(.title, design: .serif)).fontWeight(.medium)
                Text("把「此刻正念」放在锁屏。只读一句提醒，也已经足够。")
                    .font(.body).lineSpacing(6).foregroundStyle(PaperPalette(scheme).secondary)
                Divider()
                guideStep("1", title: "长按锁屏", detail: "解锁 iPhone 后，在锁屏空白处长按，选择「自定」。").accessibilityIdentifier("widgetGuide.instructions")
                guideStep("2", title: "选择锁定屏幕", detail: "轻点时间下方的小组件区域，打开小组件列表；若想添加单行版本，轻点日期旁的区域。")
                guideStep("3", title: "找到「此刻正念」", detail: "添加矩形小组件，再点「完成」；日期旁也可添加单行版本。如果列表没有出现，可先打开一次 App 后再试。")
                Divider()
                ReadingBlock(title: "安静更新，不催促", text: "提醒随一天中的四个时段变化，具体刷新时间由系统安排。小组件不会发通知；轻点它可以进入对应练习。")
                ReadingBlock(title: "也可以先不设置", text: "小组件由你手动添加，不影响 App 内的任何练习。以后随时可以在「设置」里再看这份说明。")
            }.padding(24)
        }.background(PaperPalette(scheme).ground).navigationTitle("锁屏小组件").navigationBarTitleDisplayMode(.inline)
            .accessibilityIdentifier("guide.widget")
    }
    private func guideStep(_ number: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 18) {
            Text(number).font(.title2.monospacedDigit()).foregroundStyle(PaperPalette(scheme).moss).frame(width: 28)
            VStack(alignment: .leading, spacing: 8) { Text(title).font(.headline); Text(detail).font(.body).lineSpacing(5).foregroundStyle(PaperPalette(scheme).secondary) }
        }.accessibilityElement(children: .combine)
    }
}

struct EvidenceView: View {
    @Environment(\.colorScheme) private var scheme
    let catalog: PracticeCatalog
    var body: some View {
        List {
            Section {
                Text("这些短练习，是日常觉察的邀请。练习不要求你立即放松，也不评判你的情绪。")
                    .font(.body).lineSpacing(5).accessibilityIdentifier("evidence.scope")
            }
            Section("怎么理解这些依据") {
                Text("书籍提供练习理念与灵感；研究提供相关背景。这里的 20–60 秒原创改写，并不是对书中练习的逐字转述，也没有被单独验证为有效的治疗方法。")
                    .lineSpacing(5)
                Text("应用参考了可核验的书籍信息、作者与出版社材料，未据此声称通读原书，也不提供未经核实的引文或页码。")
                    .font(.subheadline).foregroundStyle(PaperPalette(scheme).secondary)
            }
            Section("书籍、研究与指导") {
                ForEach(catalog.sources) { source in NavigationLink { SourceDetailView(source: source) } label: { SourceRow(source: source) } }
            }
            Section("你始终可以停下来") {
                Text("如果练习让你不舒服，可以立即停止，看看周围，回到熟悉的活动。这里不能替代专业医疗或心理支持。")
                    .lineSpacing(5)
            }
        }.navigationTitle("练习依据与边界").navigationBarTitleDisplayMode(.inline).accessibilityIdentifier("guide.evidence")
    }
}

struct PracticeSourcesView: View {
    let practice: Practice
    let catalog: PracticeCatalog
    var body: some View {
        List {
            Section("为什么这样练习") { Text(practice.purpose).lineSpacing(5) }
            Section("适合什么时候") { Text(practice.context).lineSpacing(5) }
            Section("依据与边界") { Text(practice.evidenceNote).lineSpacing(5) }
            Section("进一步了解") {
                ForEach(catalog.sources(for: practice)) { source in NavigationLink { SourceDetailView(source: source) } label: { SourceRow(source: source) } }
            }
        }.navigationTitle("练习说明").navigationBarTitleDisplayMode(.inline).accessibilityIdentifier("session.sources")
    }
}

struct SourceRow: View {
    @Environment(\.colorScheme) private var scheme
    let source: SourceReference
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(source.title).font(.headline)
            Text("\(source.author) · \(source.year)").font(.subheadline).foregroundStyle(PaperPalette(scheme).secondary)
            Text(source.kind == "book" ? "书籍 · 练习灵感" : source.kind == "research" ? "研究 · 背景证据" : "指导材料")
                .font(.caption).foregroundStyle(PaperPalette(scheme).secondary)
        }.padding(.vertical, 6)
    }
}

struct SourceDetailView: View {
    @Environment(\.colorScheme) private var scheme
    let source: SourceReference
    var body: some View {
        List {
            Section { SourceRow(source: source) }
            Section("参考内容") { Text(source.summary).lineSpacing(5) }
            Section("不能据此推断") { Text(source.limitation).lineSpacing(5) }
            if let url = URL(string: source.url), ["https", "http"].contains(url.scheme ?? "") {
                Section { Link(destination: url) { Label("打开原始来源", systemImage: "arrow.up.right.square").frame(minHeight: 44) } }
                footer: { Text("将在浏览器中打开外部网页。").foregroundStyle(PaperPalette(scheme).secondary) }
            }
        }.navigationTitle("来源详情").navigationBarTitleDisplayMode(.inline)
    }
}

struct PrivacyView: View {
    var body: some View {
        List {
            Section("只留在你的设备") {
                Text("收藏、练习记录和外观偏好保存在本机应用数据中。无需注册账户；应用不收集分析数据，不包含广告或追踪服务。")
                    .lineSpacing(5).accessibilityIdentifier("privacy.local")
            }
            Section("离线就能使用") {
                Text("所有练习内容都随应用提供。练习、小组件与本地陪伴不需要网络；只有主动打开来源链接时，才会跳转到外部网页。")
                    .lineSpacing(5)
            }
            Section("由你决定保留什么") {
                Text("最近 100 次练习保存在本机。你可以在设置中单独清空记录，或删除记录、收藏并还原偏好。系统设备备份是否包含应用数据，由你的系统备份设置决定。")
                    .lineSpacing(5)
            }
            Section("关于锁屏") {
                Text("小组件和实时活动只显示通用练习邀请，不显示你的练习记录与收藏。实时活动由你开启，也可以随时结束。")
                    .lineSpacing(5)
            }
        }.navigationTitle("隐私与本地数据").navigationBarTitleDisplayMode(.inline).accessibilityIdentifier("guide.privacy")
    }
}
