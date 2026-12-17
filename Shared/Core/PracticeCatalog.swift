import Foundation

public struct PracticeCatalog: Sendable {
    public let practices: [Practice]
    public let sources: [SourceReference]
    public init(practicesData: Data, sourcesData: Data) throws {
        practices = try JSONDecoder().decode([Practice].self, from: practicesData)
        sources = try JSONDecoder().decode([SourceReference].self, from: sourcesData)
        try validate()
    }
    private init(practices: [Practice], sources: [SourceReference]) {
        self.practices = practices
        self.sources = sources
    }
    public var availableFamilies: [PracticeFamily] {
        let included = Set(practices.map(\.family))
        return PracticeFamily.allCases.filter(included.contains)
    }

    public func practice(id: String) -> Practice? { practices.first { $0.id == id } }
    /// Extension fallback links remain valid when the main app has its healthy catalog.
    public func routablePractice(id: String) -> Practice? {
        practice(id: id) ?? Self.fallback.practice(id: id)
    }
    public func practices(in family: PracticeFamily) -> [Practice] { practices.filter { $0.family == family } }
    public func sources(for practice: Practice) -> [SourceReference] { practice.sourceIDs.compactMap { id in sources.first { $0.id == id } } }
    public static func load(bundle: Bundle = .main) throws -> PracticeCatalog {
        #if SWIFT_PACKAGE
        let resources = bundle.bundleURL == Bundle.main.bundleURL ? Bundle.module : bundle
        #else
        let resources = bundle
        #endif
        func data(_ name: String) throws -> Data {
            guard let url = resources.url(forResource: name, withExtension: "json")
                ?? resources.url(forResource: name, withExtension: "json", subdirectory: "Resources") else {
                throw CatalogError.missingResource(name)
            }
            return try Data(contentsOf: url)
        }
        return try PracticeCatalog(practicesData: data("practices"), sourcesData: data("sources"))
    }

    /// Stable within each local 00/06/12/18 period, including dates before the reference day.
    public func suggested(at date: Date, calendar: Calendar = .current) -> Practice {
        guard date.timeIntervalSinceReferenceDate.isFinite else { return practices[0] }
        let reference = calendar.startOfDay(for: Date(timeIntervalSince1970: 0))
        let day = calendar.dateComponents([.day], from: reference, to: calendar.startOfDay(for: date)).day ?? 0
        let period = calendar.component(.hour, from: date) / 6
        let cycle = Self.dailyChoices.count
        let row = Self.dailyChoices[((day % cycle) + cycle) % cycle]
        if row.indices.contains(period), let choice = practice(id: row[period]) { return choice }
        // A partial or fallback catalog may not have the curated ID.
        let count = practices.count
        let dayIndex = ((day % count) + count) % count
        return practices[(dayIndex * 4 + period) % count]
    }

    private func validate() throws {
        func require(_ condition: Bool, _ reason: String) throws {
            if !condition { throw CatalogError.invalidCatalog(reason) }
        }
        func filled(_ values: [String]) -> Bool {
            values.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        }
        try require(!practices.isEmpty && !sources.isEmpty, "目录和来源不能为空")
        try require(Set(practices.map(\.id)).count == practices.count, "练习 ID 重复")
        try require(Set(sources.map(\.id)).count == sources.count, "来源 ID 重复")
        let sourceIDs = Set(sources.map(\.id))
        for source in sources {
            try require(isStableIdentifier(source.id), "来源 ID 无效：\(source.id)")
            try require(["book", "research", "guidance"].contains(source.kind), "来源类型无效：\(source.id)")
            try require(filled([source.title, source.author, source.year, source.summary, source.limitation]), "来源字段为空：\(source.id)")
            let url = URLComponents(string: source.url)
            try require(["https", "http"].contains(url?.scheme?.lowercased() ?? "") && !(url?.host?.isEmpty ?? true) && url?.user == nil && url?.password == nil, "来源链接无效：\(source.id)")
            // An overflowing explicit port also reads as nil, so inspect its range first.
            if let portRange = url?.rangeOfPort, !portRange.isEmpty {
                try require((0...65535).contains(url?.port ?? -1), "来源链接端口无效：\(source.id)")
            }
        }
        for practice in practices {
            try require(isStableIdentifier(practice.id), "练习 ID 无效：\(practice.id)")
            try require(filled([practice.title, practice.subtitle, practice.invitation, practice.anchorText, practice.supportText, practice.purpose, practice.context, practice.evidenceNote, practice.closing]), "练习字段为空：\(practice.id)")
            // Match the release validator's Unicode code-point limit.
            try require(practice.invitation.unicodeScalars.count <= 16, "邀请语过长：\(practice.id)")
            try require((3...4).contains(practice.steps.count), "引导段落数无效：\(practice.id)")
            try require(practice.steps.allSatisfy { filled([$0.text]) }, "引导内容为空：\(practice.id)")
            try require(!practice.sourceIDs.isEmpty && Set(practice.sourceIDs).count == practice.sourceIDs.count && practice.sourceIDs.allSatisfy(sourceIDs.contains), "来源引用无效：\(practice.id)")
        }
    }
    public static var fallback: PracticeCatalog {
        PracticeCatalog(practices: [Practice(
            id: "sight-here", family: .sight, title: "看看此刻", subtitle: "从眼前开始",
            invitation: "看看眼前的一样东西",
            anchorText: "看看眼前一样东西，留意其中的一点颜色。",
            supportText: "不必特别专注，走神后再轻轻看见它。",
            steps: [
                PracticeStep(text: "看看眼前一样东西，留意它的颜色。"),
                PracticeStep(text: "留意它的形状。不必特别专注，走神后轻轻返回。"),
                PracticeStep(text: "不方便看时，也可以感觉手的一处接触。随时可以离开。")
            ],
            purpose: "从眼前的事物开始，练习注意和温和返回。",
            context: "适合此刻方便看看周围的时候。", sourceIDs: [],
            evidenceNote: "这是原创日常提示，未单独验证效果。",
            closing: "带着这一点觉察，继续生活。"
        )], sources: [])
    }
}

public enum CatalogError: Error, LocalizedError, Sendable {
    case missingResource(String)
    case invalidCatalog(String)
    public var errorDescription: String? {
        switch self {
        case .missingResource(let name): "找不到内置资源：\(name)"
        case .invalidCatalog(let reason): "内置内容无效：\(reason)"
        }
    }
}

func isStableIdentifier(_ value: String) -> Bool {
    value.range(of: "^[a-z0-9]+(?:-[a-z0-9]+)*$", options: .regularExpression) != nil
}


/// Family choices live only in the current app model.
public struct HomePracticeSelection {
    private var selectedPracticeID: String?
    private var rememberedIDs: [PracticeFamily: String] = [:]

    public init() {}

    public func suggestion(in catalog: PracticeCatalog, at date: Date, calendar: Calendar = .current) -> Practice {
        selectedPracticeID.flatMap { catalog.practice(id: $0) } ?? catalog.suggested(at: date, calendar: calendar)
    }

    public var hasManualChoice: Bool { selectedPracticeID != nil }

    public mutating func select(_ family: PracticeFamily, in catalog: PracticeCatalog,
                                at date: Date, calendar: Calendar = .current, feeling: Feeling? = nil) {
        // Keep emotion-based suggestions separate from the ordinary family history.
        // A second tap may offer another cue for this sense, but never a different mood.
        if let feeling {
            let choices = catalog.suggestions(for: feeling).filter { $0.family == family }
            guard let first = choices.first else { return }
            if let index = choices.firstIndex(where: { $0.id == selectedPracticeID }) {
                selectedPracticeID = choices[(index + 1) % choices.count].id
            } else {
                selectedPracticeID = first.id
            }
            return
        }
        guard let first = catalog.practices(in: family).first else { return }
        let outgoing = suggestion(in: catalog, at: date, calendar: calendar)
        rememberedIDs[outgoing.family] = outgoing.id
        selectedPracticeID = rememberedIDs[family] ?? first.id
    }
}

extension HomePracticeSelection {
    public mutating func choose(_ feeling: Feeling?, in catalog: PracticeCatalog) {
        selectedPracticeID = feeling == nil ? nil : catalog.suggestions(for: feeling).first?.id
    }

    public mutating func advance(feeling: Feeling?, in catalog: PracticeCatalog, at date: Date,
                                 direction: Int = 1) {
        guard direction != 0 else { return }
        let options = catalog.suggestions(for: feeling)
        guard !options.isEmpty else { return }
        let current = suggestion(in: catalog, at: date)
        let step = direction < 0 ? -1 : 1
        let index = options.firstIndex(of: current) ?? (step > 0 ? -1 : 0)
        selectedPracticeID = options[(index + step + options.count) % options.count].id
    }
}
