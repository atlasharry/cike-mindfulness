import SwiftUI

struct LibraryView: View {
    @Bindable var model: AppModel
    @State private var family: PracticeFamily?
    @State private var occasion: Occasion?
    @State private var onlyFavorites = false
    @State private var searching = false
    @State private var query = ""
    @FocusState private var searchFocused: Bool
    @Environment(\.colorScheme) private var scheme
    @Environment(\.pageTone) private var tone
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    private var palette: PaperPalette { PaperPalette(scheme, tone) }
    private var animate: Bool { !reduceMotion && model.preferences.motionEnabled }
    private var occasions: [Occasion] {
        [Occasion.meal, .exercise, .work, .arrival, .morning, .evening, .breakTime, .waiting, .reply, .afterMeeting].filter { moment in
            moment.suggestions.contains { model.catalog.practice(id: $0) != nil }
        }
    }

    private var collection: [Practice] {
        // Show one example of each sense before showing a second from any one family.
        // Build this order before filtering so removing a bookmark never reorders its neighbors.
        let entries = model.catalog.readingOrder
        guard onlyFavorites else { return entries }
        let saved = model.preferences.favoriteIDs
        let outsideCatalog = saved.subtracting(entries.map(\.id))
        // A saved widget invitation can still be opened after its catalog recovers.
        return entries.filter { saved.contains($0.id) }
            + outsideCatalog.sorted().compactMap(model.catalog.routablePractice(id:))
    }

    private func results(in practices: [Practice]) -> [Practice] {
        // An occasion has its own reading order, starting with the most specific invitation.
        let ordered = occasion?.suggestions.compactMap { id in practices.first { $0.id == id } } ?? practices
        let scoped = ordered.filter { family == nil || $0.family == family }
        return model.catalog.matching(query, in: scoped)
    }

    @State private var showingAll = false

    init(model: AppModel) {
        self.model = model
        _onlyFavorites = State(initialValue: model.favoritesOnArrival)
    }

    private var onShelf: Bool {
        !showingAll && !searching && !onlyFavorites && occasion == nil && family == nil && !occasions.isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {
            heading.padding(.leading, onShelf ? 26 : 12).padding(.trailing, 15).padding(.top, 12)
            if onShelf {
                shelf
            } else {
                catalogList
            }
        }
        .scrollDismissesKeyboard(.immediately)
        .background(palette.ground.ignoresSafeArea())
        .tint(palette.accent)
        .foregroundStyle(palette.ink)
        .navigationTitle("练习")
        .toolbar(.hidden, for: .navigationBar)
        .onChange(of: searching) { _, open in searchFocused = open }
        .onDisappear { searchFocused = false }
    }

    private var shelf: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("按场景选择")
                        .font(.subheadline).foregroundStyle(palette.secondary)
                    Spacer()
                    Button {
                        model.feedback(.selection)
                        showingAll = true
                    } label: {
                        HStack(spacing: 5) {
                            Text("全部 \(collection.count) 条")
                            Image(systemName: "chevron.right").font(.caption2.weight(.medium))
                        }.font(.subheadline).frame(minHeight: 44)
                    }
                    .buttonStyle(FastPressStyle()).foregroundStyle(palette.accent)
                    .accessibilityIdentifier("library.all")
                }.padding(.horizontal, 6)
                let cols = typeSize >= .xxLarge
                    ? [GridItem(.flexible())]
                    : [GridItem(.adaptive(minimum: 137, maximum: 244), spacing: 13)]
                LazyVGrid(columns: cols, spacing: 13) {
                    ForEach(occasions) { moment in
                        let count = moment.suggestions.filter { model.catalog.practice(id: $0) != nil }.count
                        Button { select(moment) } label: {
                            MomentTile(moment: moment, count: count)
                        }
                        .buttonStyle(FastPressStyle(pressedScale: 0.965))
                        .accessibilityLabel(moment.title + "，" + String(count) + " 条练习")
                        .accessibilityIdentifier("library.occasion.\(moment.rawValue)")
                    }
                }
            }.padding(.horizontal, 20).padding(.bottom, 36)
        }
        .scrollIndicators(.hidden).scrollBounceBehavior(.basedOnSize)
    }

    private var catalogList: some View {
        let practices = collection
        let filtered = results(in: practices)
        return List {
            VStack(alignment: .leading, spacing: 5) {
                if searching {
                    searchBar.padding(.horizontal, 20)
                } else if let occasion {
                    HStack(spacing: 16) {
                        Image("Moment-" + occasion.rawValue).resizable().scaledToFit()
                            .frame(width: 78, height: 68).accessibilityHidden(true)
                        Text(occasion.prompt).font(.subheadline).lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                            .foregroundStyle(palette.secondary)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 20).padding(.vertical, 10)
                    .background(occasion.surface(dark: palette.dark), in: RoundedRectangle(cornerRadius: 23))
                    .padding(.horizontal, 20)
                }
                filters.padding(.horizontal, 25)
            }
            .padding(.top, 11).padding(.bottom, 3)
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)

            if filtered.isEmpty {
                emptyState(in: practices)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            } else {
                ForEach(filtered) { practice in
                    practiceRow(practice)
                        .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 14))
                        .listRowBackground(Color.clear)
                        .listRowSeparatorTint(palette.secondary.opacity(0.16))
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .animation(animate && !searchFocused ? InteractionMotion.list : nil, value: filtered.map(\.id))
    }

    private var heading: some View {
        HStack(spacing: 7) {
            if !onShelf && !occasions.isEmpty {
                RoundAction(symbol: "chevron.left", title: "返回场景") { reset() }
                    .accessibilityIdentifier("library.reset")
            }
            Text(onShelf ? "练习" : occasion?.title ?? (onlyFavorites ? "我的收藏" : searching ? "搜索练习" : "全部练习"))
                .font(.reading(onShelf ? 30 : 25)).tracking(1.6).accessibilityAddTraits(.isHeader)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if onShelf {
                RoundAction(symbol: "bookmark", title: "我的收藏") {
                    onlyFavorites = true
                    model.feedback(.selection)
                }.accessibilityIdentifier("library.openFavorites")
            }
            if searching {
                RoundAction(symbol: "xmark", title: "取消搜索") { toggleSearch() }
                    .accessibilityIdentifier("library.cancelSearch")
            } else {
                RoundAction(symbol: "magnifyingglass", title: "搜索练习") { toggleSearch() }
                    .accessibilityIdentifier("library.search")
            }
        }
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(palette.secondary)
                .accessibilityHidden(true)
            TextField("搜练习、感官或场景", text: $query)
                .focused($searchFocused)
                .submitLabel(.search)
                .onSubmit { searchFocused = false }
                .autocorrectionDisabled()
                .accessibilityHint("例如睡前呼吸，或地铁视觉")
                .accessibilityIdentifier("library.query")
            if !query.isEmpty {
                Button {
                    query = ""
                    searchFocused = true
                    model.feedback(.selection)
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(palette.secondary)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(FastPressStyle()).accessibilityLabel("清空关键词")
                .accessibilityIdentifier("library.clearQuery")
            }
        }
        .padding(.leading, 16).padding(.trailing, query.isEmpty ? 16 : 2)
        .frame(minHeight: 50)
        .background(palette.raised, in: RoundedRectangle(cornerRadius: 16))
    }

    private var filters: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 8))
        return layout {
            Menu {
                Toggle("全部方式", isOn: choice(nil, for: $family))
                    .accessibilityIdentifier("library.family.all")
                ForEach(model.catalog.availableFamilies) { item in
                    Toggle(isOn: choice(item, for: $family)) {
                        Label(item.title, systemImage: item.symbol)
                    }
                    .accessibilityIdentifier("library.family.\(item.rawValue)")
                }
            } label: {
                menuLabel(family?.title ?? "全部方式")
            }
            .buttonStyle(FastPressStyle())
            .accessibilityIdentifier("library.family")
            if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
            Toggle(isOn: Binding(
                get: { onlyFavorites },
                set: { value in
                    searchFocused = false
                    onlyFavorites = value
                    model.feedback(.selection)
                }
            )) {
                Label("收藏", systemImage: onlyFavorites ? "bookmark.fill" : "bookmark")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(onlyFavorites ? palette.ink : palette.secondary)
                    .padding(.horizontal, 10)
                    .frame(minHeight: 44)
                    .background(onlyFavorites ? palette.wash : Color.clear, in: Capsule())
            }
            .toggleStyle(.button)
            .buttonStyle(FastPressStyle())
            .accessibilityIdentifier("library.favorites")
        }
    }

    private func menuLabel(_ title: String) -> some View {
        HStack(spacing: 8) {
            Text(title).font(.subheadline.weight(.medium))
            Image(systemName: "chevron.down").font(.caption.weight(.semibold))
        }
        .foregroundStyle(palette.ink)
        .frame(minHeight: 44)
    }

    private func choice<Value: Equatable>(_ value: Value?, for current: Binding<Value?>) -> Binding<Bool> {
        Binding(get: { current.wrappedValue == value }, set: { selected in
            guard selected else { return }
            current.wrappedValue = value
            searchFocused = false
            model.feedback(.selection)
        })
    }

    private func emptyState(in practices: [Practice]) -> some View {
        let unavailable = onlyFavorites && practices.isEmpty && !model.preferences.favoriteIDs.isEmpty
        let otherFavorites = onlyFavorites && !practices.isEmpty
        return VStack(spacing: 14) {
            Image(systemName: onlyFavorites ? "bookmark" : "magnifyingglass")
                .font(.title).foregroundStyle(palette.accent).accessibilityHidden(true)
            Group {
                if unavailable {
                    Text("收藏的练习暂时无法显示")
                        .accessibilityIdentifier("library.favoritesUnavailable")
                } else if onlyFavorites && practices.isEmpty {
                    Text("把用得上的留在这里")
                } else if otherFavorites, let family, occasion == nil, query.isEmpty {
                    Text("还没收藏「\(family.title)」的练习")
                } else {
                    Text("没有符合条件的练习")
                }
            }
            .font(.headline)
            Text(unavailable ? "收藏记录仍保存在这台设备上。"
                : onlyFavorites && practices.isEmpty ? "轻点练习右侧的书签，下次就能在这里找到。"
                : "试试换个关键词，或放宽筛选条件。")
                .font(.subheadline).lineSpacing(4).foregroundStyle(palette.secondary)
            Button(otherFavorites ? "查看全部收藏" : "看看全部练习") {
                reset(keepingFavorites: otherFavorites)
            }
            .buttonStyle(FastPressStyle(surface: .tinted))
            .foregroundStyle(palette.accent)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }

    private func practiceRow(_ practice: Practice) -> some View {
        let saved = model.preferences.favoriteIDs.contains(practice.id)
        return HStack(spacing: 8) {
            Button {
                searchFocused = false
                model.start(practice, in: occasion)
            } label: {
                HStack(spacing: 14) {
                    if !typeSize.isAccessibilitySize {
                        FormStill(family: practice.family)
                            .frame(width: 51, height: 51)
                            .accessibilityHidden(true)
                    }
                    VStack(alignment: .leading, spacing: 7) {
                        Text(practice.title).font(.reading(19, relativeTo: .headline)).foregroundStyle(palette.ink)
                        Text(practice.subtitle).font(.subheadline).lineSpacing(3)
                            .foregroundStyle(palette.secondary)
                    }
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(minHeight: 64)
                .padding(.vertical, 10)
                .contentShape(Rectangle())
            }
            .buttonStyle(FastPressStyle(pressedScale: 0.985))
            .accessibilityLabel("\(practice.title)，\(practice.family.title)，\(practice.subtitle)")
            .accessibilityHint("打开练习")
            .accessibilityIdentifier("practice.\(practice.id)")

            Button { save(practice) } label: {
                Image(systemName: saved ? "bookmark.fill" : "bookmark")
                    .font(.system(size: 18, weight: .regular))
                    .contentTransition(animate ? .symbolEffect(.replace) : .identity)
                    .foregroundStyle(saved ? palette.accent : palette.secondary)
                    .frame(width: 48, height: 48)
                    .contentShape(Rectangle())
            }
            .buttonStyle(FastPressStyle(pressedScale: 0.88))
            .accessibilityLabel("\(saved ? "取消收藏" : "收藏")，\(practice.title)")
            .accessibilityIdentifier("library.bookmark.\(practice.id)")
        }
        .swipeActions(edge: .trailing) {
            Button { save(practice) } label: {
                Label(saved ? "取消收藏" : "收藏", systemImage: saved ? "bookmark.slash" : "bookmark")
            }
            .tint(palette.accent)
        }
    }

    private func select(_ moment: Occasion) {
        searchFocused = false
        withAnimation(animate ? InteractionMotion.selection : nil) {
            occasion = occasion == moment ? nil : moment
        }
        model.feedback(.selection)
    }

    private func toggleSearch() {
        searchFocused = false
        withAnimation(animate ? InteractionMotion.reading : nil) {
            searching.toggle()
            query = ""
        }
        model.feedback(.selection)
    }

    private func reset(keepingFavorites: Bool = false) {
        searchFocused = false
        withAnimation(animate ? InteractionMotion.list : nil) {
            searching = false
            showingAll = false
            query = ""
            family = nil
            occasion = nil
            onlyFavorites = keepingFavorites
        }
        model.feedback(.selection)
    }

    private func save(_ practice: Practice) {
        withAnimation(animate ? InteractionMotion.list : nil) {
            model.toggleFavorite(practice.id)
        }
    }
}

extension Occasion {
    var prompt: String {
        switch self {
        case .meal: "从筷子落在手里的分量，到碗沿的一小片光。挑一句，放下手机，慢慢吃。"
        case .exercise: "出发前，或停下休息时。活动中请收起手机，留意周围。"
        case .work: "坐到桌前，或者刚写完一行字。给两件事之间留一点空隙。"
        case .arrival: "等车、到站或坐稳之后，留意鞋底、衣袖和远近的声音。"
        case .morning: "醒来以后，先留意房间的光，或者掌心里那杯水。"
        case .evening: "躺好以后，从被子的触感和房间的声音开始。"
        case .breakTime: "暂时离开屏幕，听听周围，或靠着椅背歇一会儿。"
        case .afterMeeting: "说了很多话以后，让注意力慢慢回到座位上。"
        case .waiting: "等页面、排队、等回复。空下来的时间可以先留给自己。"
        case .reply: "消息响过，先感受一下握手机的手，再决定怎样回复。"
        }
    }

    func surface(dark: Bool) -> Color {
        let value: (UInt32,UInt32)
        switch self {
        case .morning: value=(0xFFF4D9,0x453829)
        case .work: value=(0xE4F1FA,0x2B4359)
        case .meal: value=(0xFCE9DF,0x543831)
        case .exercise: value=(0xDFF4EF,0x294440)
        case .arrival: value=(0xE2F4F9,0x243D4D)
        case .evening: value=(0xE5EEFA,0x2F4057)
        case .reply: value=(0xFDE9E6,0x533536)
        case .waiting: value=(0xFAF0DB,0x4B3B29)
        case .breakTime: value=(0xEDF3DC,0x3A432F)
        case .afterMeeting: value=(0xE6F3EF,0x2D4646)
        }
        return Color(hex: dark ? value.1 : value.0)
    }
}

private struct MomentTile: View {
    let moment: Occasion
    let count: Int
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize
    private var palette: PaperPalette { PaperPalette(scheme,.sky) }
    var body: some View {
        let art = Image("Moment-" + moment.rawValue)
            .resizable().interpolation(.high).scaledToFit()
            .shadow(color: Color.black.opacity(0.085), radius: 5, x: 0, y: 5)
        let title = Text(moment.title).font(.reading(20, relativeTo: .headline))
            .tracking(0.6).foregroundStyle(palette.ink)
        let detail = Text("\(count) 条").font(.footnote).foregroundStyle(palette.secondary)
        return Group {
            if typeSize.isAccessibilitySize || typeSize >= .xxLarge {
                HStack(spacing: 16) {
                    art.frame(width: 74, height: 70)
                    VStack(alignment: .leading, spacing: 6) { title; detail }
                    Spacer()
                }.padding(14)
            } else {
                ZStack(alignment: .bottomLeading) {
                    art.frame(width: 112, height: 94).padding(.trailing, 4).padding(.top, 3)
                        .frame(maxWidth: .infinity, maxHeight: .infinity,alignment: .topTrailing)
                    HStack(alignment: .lastTextBaseline, spacing: 4) {
                        title.fixedSize(horizontal: true, vertical: false)
                        Spacer(minLength: 0)
                        detail
                    }.padding(.horizontal, 15).padding(.bottom, 13)
                }.frame(maxWidth: .infinity).frame(height: 138)
            }
        }
        .background(moment.surface(dark: palette.dark), in: RoundedRectangle(cornerRadius: 23, style:.continuous))
        .contentShape(Rectangle())
    }
}
