import SwiftUI

struct LibraryView: View {
    @Bindable var model: AppModel
    @State private var family: PracticeFamily?
    @State private var onlyFavorites = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    private var palette: PaperPalette { PaperPalette(scheme) }
    private var collection: [Practice] {
        let entries = model.catalog.practices
        guard onlyFavorites else { return entries }
        let saved = model.preferences.favoriteIDs
        let outsideCatalog = saved.subtracting(entries.map(\.id))
        // A saved widget invitation can still be opened after its catalog recovers.
        return entries.filter { saved.contains($0.id) }
            + outsideCatalog.sorted().compactMap(model.catalog.routablePractice(id:))
    }

    var body: some View {
        let practices = collection
        let filtered = practices.filter { family == nil || $0.family == family }
        let filterLayout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))
        List {
            Section {
                filterLayout {
                    Menu {
                        Toggle("全部练习", isOn: Binding(
                            get: { family == nil },
                            set: { if $0 { family = nil } }
                        ))
                        .accessibilityIdentifier("library.family.all")
                        ForEach(model.catalog.availableFamilies) { item in
                            Toggle(isOn: Binding(
                                get: { family == item },
                                set: { if $0 { family = item } }
                            )) {
                                Label(item.title, systemImage: item.symbol)
                            }
                            .accessibilityIdentifier("library.family.\(item.rawValue)")
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text(family?.title ?? "全部练习")
                                .contentTransition(.opacity)
                                .animation(reduceMotion ? nil : InteractionMotion.reading, value: family)
                            Image(systemName: "chevron.down").font(.caption.weight(.medium))
                        }.font(.subheadline).frame(minHeight: 44)
                    }
                    .buttonStyle(FastPressStyle())
                    .accessibilityIdentifier("library.family")
                    if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
                    Toggle(isOn: $onlyFavorites) {
                        Label("收藏", systemImage: onlyFavorites ? "bookmark.fill" : "bookmark")
                            .contentTransition(reduceMotion ? .identity : .symbolEffect(.replace, options: .nonRepeating.speed(1.8)))
                    }
                    .toggleStyle(.button).buttonStyle(FastPressStyle(surface: .tinted))
                    .buttonBorderShape(.capsule).frame(minHeight: 44)
                    .accessibilityIdentifier("library.favorites")
                }
            }.listRowBackground(Color.clear).listRowSeparator(.hidden)

            if filtered.isEmpty {
                let hasOtherFavorites = onlyFavorites && !practices.isEmpty
                let hasUnavailableFavorites = onlyFavorites && practices.isEmpty && !model.preferences.favoriteIDs.isEmpty
                ContentUnavailableView {
                    if hasUnavailableFavorites {
                        Label("收藏的练习暂时无法显示", systemImage: "bookmark")
                            .accessibilityIdentifier("library.favoritesUnavailable")
                    } else if hasOtherFavorites, let family {
                        Label("还没收藏「\(family.title)」的练习", systemImage: "bookmark")
                    } else if onlyFavorites {
                        Label("把用得上的留在这里", systemImage: "bookmark")
                    } else {
                        Label("这个落点暂时没有练习", systemImage: "square.stack")
                    }
                } description: {
                    if hasUnavailableFavorites {
                        Text("收藏记录仍保存在这台设备上。")
                    } else if onlyFavorites && practices.isEmpty {
                        Text("在练习里轻点收藏，下次就容易找到了。")
                    }
                } actions: {
                    Button(hasOtherFavorites ? "查看全部收藏" : "看看全部练习") {
                        family = nil
                        onlyFavorites = hasOtherFavorites
                    }
                        .frame(minHeight: 44)
                        .buttonStyle(FastPressStyle())
                }.listRowBackground(Color.clear)
            } else {
                ForEach(PracticeFamily.allCases) { group in
                    let entries = filtered.filter { $0.family == group }
                    if !entries.isEmpty {
                        Section {
                            ForEach(entries) { practice in practiceRow(practice) }
                        } header: {
                            HStack(spacing: 9) {
                                Image(systemName: group.symbol).accessibilityHidden(true)
                                Text(group.title)
                            }
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.secondary)
                            .textCase(nil)
                            .padding(.top, 12).padding(.bottom, 5)
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(palette.ground)
        .navigationTitle("练习")
        .animation(reduceMotion ? nil : InteractionMotion.list, value: filtered.map(\.id))
    }

    private func practiceRow(_ practice: Practice) -> some View {
        Button { model.start(practice) } label: {
            HStack(alignment: .center, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(practice.title).font(.body.weight(.medium)).foregroundStyle(palette.ink)
                    Text(practice.subtitle).font(.subheadline).lineSpacing(3)
                        .foregroundStyle(palette.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                if model.preferences.favoriteIDs.contains(practice.id) {
                    Image(systemName: "bookmark.fill").font(.caption)
                        .foregroundStyle(palette.accent).accessibilityLabel("已收藏")
                        .transition(reduceMotion ? .opacity : .scale(scale: 0.8).combined(with: .opacity))
                }
                Image(systemName: "chevron.right").font(.caption.weight(.medium))
                    .foregroundStyle(palette.secondary).accessibilityHidden(true)
            }.padding(.vertical, 10).frame(minHeight: 60).contentShape(Rectangle())
        }
        .buttonStyle(FastPressStyle(pressedScale: 0.985))
        .accessibilityIdentifier("practice.\(practice.id)")
        .listRowBackground(palette.raised)
        .swipeActions(edge: .trailing) {
            Button {
                withAnimation(reduceMotion ? nil : InteractionMotion.list) { model.toggleFavorite(practice.id) }
            } label: {
                Label(model.preferences.favoriteIDs.contains(practice.id) ? "取消收藏" : "收藏", systemImage: "bookmark")
            }.tint(Color("AccentColor"))
        }
    }
}
