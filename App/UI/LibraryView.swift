import SwiftUI

struct LibraryView: View {
    @Bindable var model: AppModel
    @State private var family: PracticeFamily?
    @State private var onlyFavorites = false
    @Environment(\.colorScheme) private var scheme
    private var filtered: [Practice] {
        model.catalog.practices.filter { (family == nil || $0.family == family) && (!onlyFavorites || model.preferences.favoriteIDs.contains($0.id)) }
    }
    var body: some View {
        List {
            Section {
                Text("从一个感官，回到眼前。")
                    .font(.body).foregroundStyle(PaperPalette(scheme).secondary).listRowSeparator(.hidden)
                HStack {
                    Menu {
                        Button("全部练习") { family = nil }.accessibilityIdentifier("library.family.all")
                        ForEach(PracticeFamily.allCases) { item in Button(item.title, systemImage: item.symbol) { family = item }.accessibilityIdentifier("library.family.\(item.rawValue)") }
                    } label: { Label(family?.title ?? "全部练习", systemImage: "line.3.horizontal.decrease").frame(minHeight: 44) }
                    .accessibilityIdentifier("library.family")
                    Spacer()
                    Toggle(isOn: $onlyFavorites) { Label("收藏", systemImage: onlyFavorites ? "bookmark.fill" : "bookmark") }
                        .toggleStyle(.button).buttonStyle(.bordered).frame(minHeight: 44)
                        .accessibilityIdentifier("library.favorites")
                }.listRowSeparator(.hidden)
            }.listRowBackground(Color.clear)
            if filtered.isEmpty {
                ContentUnavailableView("这里还没有练习", systemImage: "bookmark", description: Text(onlyFavorites ? "在练习中轻点收藏，留给下一次回来。也可以换一个分类。" : "换一个分类，再找一处落脚点。").foregroundStyle(PaperPalette(scheme).secondary))
                    .listRowBackground(Color.clear)
            } else {
                ForEach(filtered) { practice in
                    Button { model.start(practice) } label: {
                        HStack(spacing: 18) {
                            ContourField(family: practice.family, animated: false).frame(width: 64, height: 76)
                            VStack(alignment: .leading, spacing: 7) {
                                Text(practice.title).font(.headline).foregroundStyle(PaperPalette(scheme).ink)
                                Text(practice.subtitle).font(.subheadline).foregroundStyle(PaperPalette(scheme).secondary).fixedSize(horizontal: false, vertical: true)
                                HStack(spacing: 8) {
                                    Text("\(practice.family.title) · \(practice.durationSeconds) 秒")
                                    if model.preferences.favoriteIDs.contains(practice.id) { Image(systemName: "bookmark.fill").accessibilityLabel("已收藏") }
                                }.font(.caption).foregroundStyle(PaperPalette(scheme).secondary)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
                        }.padding(.vertical, 12)
                    }
                    .accessibilityIdentifier("practice.\(practice.id)")
                    .listRowBackground(Color.clear)
                    .swipeActions(edge: .trailing) {
                        Button { model.toggleFavorite(practice.id) } label: { Label(model.preferences.favoriteIDs.contains(practice.id) ? "取消收藏" : "收藏", systemImage: "bookmark") }.tint(PaperPalette(scheme).moss)
                    }
                }
            }
        }.listStyle(.plain).scrollContentBackground(.hidden)
            .background(PaperPalette(scheme).ground).navigationTitle("练习")
    }
}
