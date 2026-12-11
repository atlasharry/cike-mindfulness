import SwiftUI

struct CompanionView: View {
    @Bindable var model: AppModel
    @State private var busy = false
    @Environment(\.colorScheme) private var scheme
    private var palette: PaperPalette { PaperPalette(scheme) }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 14) {
                    Text("看见时，就回来一下。")
                        .font(.title2.weight(.regular)).lineSpacing(5)
                    Text("不用打开练习，也可以感受手的接触，或看看眼前的一件东西。")
                        .font(.body).lineSpacing(5).foregroundStyle(palette.secondary)
                }.padding(.vertical, 12)
                    .accessibilityIdentifier("companion.introduction")
            }.listRowBackground(Color.clear)

            Section {
                NavigationLink { WidgetGuideView() } label: {
                    VStack(alignment: .leading, spacing: 7) {
                        Label("添加锁屏小组件", systemImage: "lock.rectangle")
                            .font(.body.weight(.medium))
                        Text("放在锁屏，留一个随时回来的入口。")
                            .font(.subheadline).foregroundStyle(palette.secondary)
                    }.padding(.vertical, 6)
                }.accessibilityIdentifier("companion.widgetGuide")
            } header: { Text("锁屏小组件") } footer: {
                Text("由你在系统锁屏中添加；内容刷新由系统安排。")
            }

            Section {
                VStack(alignment: .leading, spacing: 12) {
                    if let invitation = model.companion.isActive
                        ? model.companion.invitation : model.suggestion.invitation {
                        Text(invitation)
                            .font(.body.weight(.medium)).lineSpacing(5)
                            .accessibilityIdentifier("companion.invitation")
                    }
                    Text(model.companion.isActive
                         ? "陪伴正在继续。看见锁屏上的邀请时，就感觉一下此刻。"
                         : "开启后，锁屏显示这句邀请；支持灵动岛的设备也会显示安静的入口。")
                        .font(.subheadline).lineSpacing(4).foregroundStyle(palette.secondary)
                }.padding(.vertical, 8)

                if model.companion.isActive {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("陪伴已开启", systemImage: "circle.dotted")
                            .accessibilityIdentifier("companion.status")
                        if let date = model.companion.endsAt {
                            Text("将在 \(date, format: .dateTime.month().day().hour().minute()) 结束")
                                .font(.subheadline).foregroundStyle(palette.secondary)
                                .accessibilityIdentifier("companion.endsAt")
                        }
                    }.padding(.vertical, 5)
                    if let practiceID = model.companion.practiceID,
                       model.catalog.routablePractice(id: practiceID) != nil {
                        Button("留在这里") {
                            model.handle(url: AppRoute.practice(practiceID).url)
                        }
                        .frame(minHeight: 44).disabled(busy)
                        .accessibilityIdentifier("companion.openPractice")
                    } else {
                        Text("这条邀请对应的练习暂时无法打开。")
                            .font(.subheadline).foregroundStyle(palette.secondary)
                            .accessibilityIdentifier("companion.practiceUnavailable")
                    }
                    Button("结束陪伴", role: .destructive) {
                        perform { await model.companion.end() }
                    }.frame(minHeight: 44).disabled(busy).accessibilityIdentifier("companion.end")
                } else {
                    Button {
                        perform { await model.companion.start(practice: model.suggestion) }
                    } label: {
                        Text(busy ? "正在开启…" : "开启 8 小时陪伴")
                            .frame(minHeight: 44)
                    }.disabled(busy || !model.companion.isSupported)
                        .accessibilityIdentifier("companion.start")
                    if !model.companion.isSupported {
                        Text("当前设备或系统设置未允许实时活动。仍可添加上方的锁屏小组件。")
                            .font(.subheadline).lineSpacing(4).foregroundStyle(palette.secondary)
                            .accessibilityIdentifier("companion.status")
                    }
                }
                if let error = model.companion.errorMessage {
                    Label(error, systemImage: "exclamationmark.circle")
                        .font(.subheadline).foregroundStyle(palette.secondary)
                        .accessibilityIdentifier("companion.error")
                }
            } header: { Text("安静陪伴") } footer: {
                Text("由你主动开启，最长约 8 小时，可随时结束。不会自动续期，也不发声音、弹窗或定时通知。系统决定显示位置与保留时长。")
            }
        }
        .scrollContentBackground(.hidden).background(palette.ground).foregroundStyle(palette.ink)
        .navigationTitle("锁屏上的一句话").navigationBarTitleDisplayMode(.inline)
        .task { await model.companion.refresh() }
    }

    private func perform(_ operation: @escaping @MainActor () async -> Void) {
        guard !busy else { return }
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
                    .accessibilityHidden(true)
                Text("每次点亮屏幕，\n都有一个回来的入口。")
                    .font(.title.weight(.regular))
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
                Text("这些不计时的原创中文提示，邀请你留意日常中的感受。不要求立即放松，也不评判情绪。")
                    .font(.body).lineSpacing(5).accessibilityIdentifier("evidence.scope")
            }
            if catalog.sources.isEmpty {
                Section {
                    Text("参考资料暂时无法显示。")
                        .lineSpacing(5)
                        .accessibilityIdentifier("evidence.sourcesUnavailable")
                }
            } else {
                Section("怎么理解这些依据") {
                    Text("这里的提示由本产品原创编写。书籍的公开介绍提供理念与灵感，研究提供背景；它们不是书中原句，也没有被单独验证为有效的治疗方法。")
                        .lineSpacing(5)
                    Text("书籍部分依据作者、出版社的公开介绍与书目信息，未作原书全文核对。这里不提供书中逐字引文或页码。")
                        .font(.subheadline).foregroundStyle(PaperPalette(scheme).secondary)
                }
                Section("书籍、研究与指导") {
                    ForEach(catalog.sources) { source in NavigationLink { SourceDetailView(source: source) } label: { SourceRow(source: source) } }
                }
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
        let sources = catalog.sources(for: practice)
        List {
            Section("为什么这样练习") { Text(practice.purpose).lineSpacing(5) }
            Section("适合什么时候") { Text(practice.context).lineSpacing(5) }
            Section("依据与边界") { Text(practice.evidenceNote).lineSpacing(5) }
            if !sources.isEmpty {
                Section("进一步了解") {
                    ForEach(sources) { source in NavigationLink { SourceDetailView(source: source) } label: { SourceRow(source: source) } }
                }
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
            if let url = URL(string: source.url), ["https", "http"].contains(url.scheme?.lowercased() ?? "") {
                Section {
                    Link(destination: url) { Label("打开原始来源", systemImage: "arrow.up.right.square").frame(minHeight: 44) }
                        .accessibilityIdentifier("source.openOriginal")
                }
                footer: { Text("将在浏览器中打开外部网页。").foregroundStyle(PaperPalette(scheme).secondary) }
            }
        }.navigationTitle("来源详情").navigationBarTitleDisplayMode(.inline)
    }
}

struct PrivacyView: View {
    var body: some View {
        List {
            Section("只留在你的设备") {
                Text("收藏、最近打开和外观偏好保存在本机应用数据中。无需注册账户；应用不收集分析数据，不包含广告或追踪服务。")
                    .lineSpacing(5).accessibilityIdentifier("privacy.local")
            }
            Section("离线就能使用") {
                Text("所有练习内容都随应用提供。练习、小组件与本地陪伴不需要网络；只有主动打开来源链接时，才会跳转到外部网页。")
                    .lineSpacing(5)
            }
            Section("由你决定保留什么") {
                Text("最近打开的 100 条记录保存在本机，只为方便找回练习。你可以在设置中单独清空记录，或删除记录、收藏并还原偏好。系统设备备份是否包含应用数据，由你的系统备份设置决定。")
                    .lineSpacing(5)
            }
            Section("关于锁屏") {
                Text("小组件和实时活动只显示通用练习邀请，不显示你的最近打开与收藏。实时活动由你开启，也可以随时结束。")
                    .lineSpacing(5)
            }
        }.navigationTitle("隐私与本地数据").navigationBarTitleDisplayMode(.inline).accessibilityIdentifier("guide.privacy")
    }
}
