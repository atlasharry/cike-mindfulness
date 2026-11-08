import SwiftUI

struct LibraryView: View {
    @Bindable var model: AppModel
    @State private var family: PracticeFamily?
    @State private var onlyFavorites = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var palette: PaperPalette { PaperPalette(scheme) }
    private var filtered: [Practice] {
        var entries = model.catalog.practices
        if onlyFavorites {
            let saved = model.preferences.favoriteIDs
            let outsideCatalog = saved.subtracting(entries.map(\.id))
            entries = entries.filter { saved.contains($0.id) }
            // A saved widget invitation can still be opened after its catalog recovers.
            entries += outsideCatalog.sorted().compactMap(model.catalog.routablePractice(id:))
        }
        return entries.filter { family == nil || $0.family == family }
    }

    var body: some View {
        List {
            Section {
                HStack(spacing: 12) {
                    Menu {
                        Button("全部练习") { family = nil }.accessibilityIdentifier("library.family.all")
                        ForEach(PracticeFamily.allCases) { item in
                            Button(item.title, systemImage: item.symbol) { family = item }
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
                    Spacer(minLength: 0)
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
                ContentUnavailableView {
                    Label("把用得上的留在这里", systemImage: "bookmark")
                } description: {
                    Text("在练习里轻点收藏，下次就容易找到了。")
                } actions: {
                    Button("看看全部练习") { onlyFavorites = false; family = nil }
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
