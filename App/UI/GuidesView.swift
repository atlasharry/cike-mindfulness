import SwiftUI

struct CompanionView: View {
    @Bindable var model: AppModel
    var offeredPractice: Practice?
    @State private var busy = false
    @State private var replacement: Replacement?
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    private var palette: PaperPalette { PaperPalette(scheme, tone) }
    private var service: CompanionService { model.companion }
    private var candidate: Practice { offeredPractice ?? model.suggestion }
    private var pinned: Practice? { service.practiceID.flatMap(model.catalog.routablePractice(id:)) }

    private struct Replacement: Identifiable {
        let id: UUID
        let practice: Practice
    }

    var body: some View {
        List {
            Section {
                VStack(spacing: 15) {
                    if service.isQuickReturn {
                        TideMark().frame(width: 42, height: 42).foregroundStyle(palette.accent)
                    } else if let family = service.isActive ? pinned?.family : candidate.family {
                        FormStill(family: family)
                            .frame(width: 60, height: 60).accessibilityHidden(true)
                    }
                    Text(service.isActive ? service.invitation ?? "锁屏陪伴" : candidate.invitation)
                        .font(.reading(25, relativeTo: .title2)).lineSpacing(6)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("companion.invitation")
                    if service.isActive {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle").accessibilityHidden(true)
                            Text("陪伴已开启").accessibilityIdentifier("companion.status")
                        }
                        .font(.subheadline.weight(.medium)).foregroundStyle(palette.accent)
                        if let date = service.endsAt {
                            Text("将在 \(date, format: .dateTime.month().day().hour().minute()) 结束")
                                .font(.subheadline).foregroundStyle(palette.secondary)
                                .accessibilityIdentifier("companion.endsAt")
                        }
                    } else {
                        Text("轻点锁屏上的「回到正念」，\n随时回到这里。")
                            .font(.callout).lineSpacing(4).foregroundStyle(palette.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("companion.introduction")
                    }
                }
                .multilineTextAlignment(.center)
                .padding(.vertical, 14).frame(maxWidth: .infinity)
            }.listRowBackground(Color.clear)

            Section {
                Toggle("打开 App 时自动开启", isOn: Binding(get: {
                    model.preferences.quickReturnEnabled
                }, set: { model.setQuickReturn($0) }))
                .accessibilityIdentifier("companion.automatic")
            } footer: {
                Text("每次打开 App，如果还没有入口，就在锁屏上留一句「回到正念」。轻点即可回来，不会显示你的记录。")
            }
            Section {
                if service.isActive {
                    if service.isQuickReturn {
                        Text("离开应用后，轻点锁屏上的入口就能回来。")
                            .font(.subheadline).foregroundStyle(palette.secondary)
                    } else if let pinned {
                        if offeredPractice == nil {
                            Button("留在这里") { model.handle(url: AppRoute.practice(pinned.id).url) }
                                .frame(minHeight: 44).disabled(busy)
                                .accessibilityIdentifier("companion.openPractice")
                        }
                    } else {
                        Text("这条邀请对应的练习暂时无法打开。")
                            .font(.subheadline).foregroundStyle(palette.secondary)
                            .accessibilityIdentifier("companion.practiceUnavailable")
                    }
                    if let id = service.sessionID, service.practiceID != candidate.id || service.invitation != candidate.invitation {
                        Button {
                            replacement = Replacement(id: id, practice: candidate)
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Label(service.isReplacing ? "正在更换提示…" : (service.isQuickReturn ? "换成这条练习" : "更换锁屏提示"), systemImage: "arrow.triangle.2.circlepath")
                                Text(candidate.invitation).font(.callout).foregroundStyle(palette.secondary)
                            }
                            .frame(minHeight: 52, alignment: .leading).padding(.vertical, 4)
                        }
                        .disabled(busy || service.isReplacing).accessibilityIdentifier("companion.replace")
                    }
                    Button("结束陪伴", role: .destructive) {
                        model.preferences.quickReturnEnabled = false
                        perform { await service.end() }
                    }.frame(minHeight: 44).disabled(busy).accessibilityIdentifier("companion.end")
                } else {
                    Button {
                        let selected = candidate
                        perform { await service.start(practice: selected) }
                    } label: {
                        Label(busy ? "正在开启…" : "开启 8 小时陪伴", systemImage: "lock.rectangle")
                            .frame(minHeight: 44)
                    }.disabled(busy || !service.isSupported)
                        .accessibilityIdentifier("companion.start")
                    if !service.isSupported {
                        Text("这台设备暂时没有允许实时活动。也可以添加下面的锁屏小组件。")
                            .font(.subheadline).lineSpacing(4).foregroundStyle(palette.secondary)
                            .accessibilityIdentifier("companion.status")
                    }
                }
                if let error = service.errorMessage {
                    Label(error, systemImage: "exclamationmark.circle")
                        .font(.subheadline).lineSpacing(4).foregroundStyle(palette.secondary)
                        .accessibilityIdentifier("companion.error")
                }
            } footer: {
                Text("单次最长约 8 小时，没有提示音。结束陪伴也会关掉自动开启。锁屏显示和首次授权由系统安排。")
            }

            Section {
                NavigationLink { WidgetGuideView() } label: {
                    VStack(alignment: .leading, spacing: 7) {
                        Label("添加锁屏小组件", systemImage: "rectangle.grid.1x2")
                            .font(.body.weight(.medium))
                        Text("随时段换一句。这里也有主屏幕小组件的添加方法。")
                            .font(.subheadline).lineSpacing(4).foregroundStyle(palette.secondary)
                    }.padding(.vertical, 6)
                }.accessibilityIdentifier("companion.widgetGuide")
            }
        }
        .scrollContentBackground(.hidden).background(palette.ground).foregroundStyle(palette.ink)
        .navigationTitle("锁屏上的入口").navigationBarTitleDisplayMode(.inline)
        .task { await service.refresh() }
        .alert(item: $replacement) { choice in
            Alert(title: Text("更换锁屏提示？"),
                  message: Text("换成「\(choice.practice.invitation)」，陪伴结束时间不变。"),
                  primaryButton: .default(Text("更换")) {
                      perform { await service.replaceInvitation(with: choice.practice, in: choice.id) }
                  }, secondaryButton: .cancel(Text("取消")))
        }
    }

    private func perform(_ operation: @escaping @MainActor () async -> Void) {
        guard !busy else { return }
        busy = true
        model.feedback(.selection)
        Task { await operation(); busy = false }
    }
}

struct WidgetGuideView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Image(systemName: "lock.rectangle.stack").font(.system(.largeTitle)).foregroundStyle(PaperPalette(scheme, tone).moss).padding(.top, 16)
                    .accessibilityHidden(true)
                Text("每次点亮屏幕，\n都有一个回来的入口。")
                    .font(.title.weight(.regular))
                Text("把「此刻正念」放在锁屏。只读一句提醒，也已经足够。")
                    .font(.body).lineSpacing(6).foregroundStyle(PaperPalette(scheme, tone).secondary)
                Divider()
                guideStep("1", title: "长按锁屏", detail: "解锁 iPhone 后，在锁屏空白处长按，选择「自定」。").accessibilityIdentifier("widgetGuide.instructions")
                guideStep("2", title: "选择锁定屏幕", detail: "轻点时间下方的小组件区域，打开小组件列表；若想添加单行版本，轻点日期旁的区域。")
                guideStep("3", title: "找到「此刻正念」", detail: "添加矩形小组件，再点「完成」；日期旁也可添加单行版本。如果列表没有出现，可先打开一次 App 后再试。")
                Divider()
                ReadingBlock(title: "安静更新，不催促", text: "提醒随一天中的四个时段变化，具体刷新时间由系统安排。小组件不会发通知；轻点它可以进入对应练习。")
                ReadingBlock(title: "在主屏幕换一句", text: "长按主屏幕上的「此刻正念」图标，选择小号或中号组件。也可以从小组件列表里添加「此刻的一句话」。轻点右下角的换句按钮，或点文字打开练习。")
                    .accessibilityIdentifier("widgetGuide.home")
                ReadingBlock(title: "也可以先不设置", text: "小组件由你手动添加，不影响 App 内的任何练习。以后随时可以在「设置」里再看这份说明。")
            }.padding(24)
        }.background(PaperPalette(scheme, tone).ground).navigationTitle("锁屏小组件").navigationBarTitleDisplayMode(.inline)
            .accessibilityIdentifier("guide.widget")
    }
    private func guideStep(_ number: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 18) {
            Text(number).font(.title2.monospacedDigit()).foregroundStyle(PaperPalette(scheme, tone).moss).frame(width: 28)
            VStack(alignment: .leading, spacing: 8) { Text(title).font(.headline); Text(detail).font(.body).lineSpacing(5).foregroundStyle(PaperPalette(scheme, tone).secondary) }
        }.accessibilityElement(children: .combine)
    }
}

struct EvidenceView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    let catalog: PracticeCatalog
    var body: some View {
        List {
            Section {
                Text("这些原创中文提示，邀请你留意日常中的感受。不要求立即放松，也不评判情绪。")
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
                    Text("练习由我们编写。书籍的公开介绍提供灵感，研究提供背景。默认的一分钟只是方便开始，练习效果没有经过单独验证。")
                        .lineSpacing(5)
                    Text("书籍部分依据作者、出版社的公开介绍与书目信息，未作原书全文核对。这里不提供书中逐字引文或页码。")
                        .font(.subheadline).foregroundStyle(PaperPalette(scheme, tone).secondary)
                }
                Section("书籍、研究与指导") {
                    ForEach(catalog.sources) { source in NavigationLink { SourceDetailView(source: source) } label: { SourceRow(source: source) } }
                }
            }
            Section("你始终可以停下来") {
                Text("如果练习让你不舒服，可以立即停止，看看周围，回到熟悉的活动。这里不能替代专业医疗或心理支持。")
                    .lineSpacing(5)
            }
        }
        .scrollContentBackground(.hidden).background(PaperPalette(scheme, tone).ground)
        .foregroundStyle(PaperPalette(scheme, tone).ink)
        .navigationTitle("练习依据与边界").navigationBarTitleDisplayMode(.inline).accessibilityIdentifier("guide.evidence")
    }
}

struct PracticeSourcesView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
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
        }
        .scrollContentBackground(.hidden).background(PaperPalette(scheme, tone).ground)
        .foregroundStyle(PaperPalette(scheme, tone).ink)
        .navigationTitle("练习说明").navigationBarTitleDisplayMode(.inline).accessibilityIdentifier("session.sources")
    }
}

struct SourceRow: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    let source: SourceReference
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(source.title).font(.headline)
            Text("\(source.author) · \(source.year)").font(.subheadline).foregroundStyle(PaperPalette(scheme, tone).secondary)
            Text(source.kind == "book" ? "书籍 · 练习灵感" : source.kind == "research" ? "研究 · 背景证据" : "指导材料")
                .font(.caption).foregroundStyle(PaperPalette(scheme, tone).secondary)
        }.padding(.vertical, 6)
    }
}

struct SourceDetailView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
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
                footer: { Text("将在浏览器中打开外部网页。").foregroundStyle(PaperPalette(scheme, tone).secondary) }
            }
        }
        .scrollContentBackground(.hidden).background(PaperPalette(scheme, tone).ground)
        .foregroundStyle(PaperPalette(scheme, tone).ink)
        .navigationTitle("来源详情").navigationBarTitleDisplayMode(.inline)
    }
}

struct PrivacyView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    var body: some View {
        List {
            Section("只留在你的设备") {
                Text("收藏、停留记录、最近打开和偏好设置保存在本机。你选择的心情只用来调整当下的推荐，不会写入记录。无需注册，应用不含广告、分析或追踪服务。")
                    .lineSpacing(5).accessibilityIdentifier("privacy.local")
            }
            Section("离线就能使用") {
                Text("练习内容随应用提供，雨声、海浪和林间声在本机合成。女声和男声是预先制作的合成语音，也可以使用系统普通话声音。无需麦克风。只有主动打开来源链接时，才会跳转到外部网页。")
                    .lineSpacing(5)
            }
            Section("由你决定保留什么") {
                Text("「我的」按实际停留记录开始时间、练习和静坐的时长，以及所选场景或自然声。暂停和后台时间会扣除。设置中可以关闭记录或清空已有数据。最近打开单独保留 100 条，方便找回。系统备份取决于设备设置。")
                    .lineSpacing(5)
            }
            Section("主屏幕小组件") {
                Text("点「换一句」时，小组件会在本机单独保存所选提示的编号、时间和时区。这个选择只在当前时段生效，不会写入最近打开，也不会更换锁屏上的提示。")
                    .lineSpacing(5)
            }
            Section("关于锁屏") {
                Text("打开应用后，锁屏默认显示「回到正念」。可在设置中关闭，或主动换成某条练习。入口不会显示个人时长、场景记录、心情或收藏。")
                    .lineSpacing(5)
            }
        }
        .scrollContentBackground(.hidden).background(PaperPalette(scheme, tone).ground)
        .foregroundStyle(PaperPalette(scheme, tone).ink)
        .navigationTitle("隐私与本地数据").navigationBarTitleDisplayMode(.inline).accessibilityIdentifier("guide.privacy")
    }
}
