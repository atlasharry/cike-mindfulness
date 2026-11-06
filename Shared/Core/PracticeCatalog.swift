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
        }
        for practice in practices {
            try require(isStableIdentifier(practice.id), "练习 ID 无效：\(practice.id)")
            try require(filled([practice.title, practice.subtitle, practice.invitation, practice.purpose, practice.context, practice.evidenceNote, practice.closing]), "练习字段为空：\(practice.id)")
            try require(practice.invitation.count <= 16, "邀请语过长：\(practice.id)")
            try require((20...60).contains(practice.durationSeconds), "练习时长无效：\(practice.id)")
            try require((3...4).contains(practice.steps.count), "步骤数无效：\(practice.id)")
            try require(practice.steps.allSatisfy { (1...60).contains($0.durationSeconds) && filled([$0.text]) }, "步骤无效：\(practice.id)")
            try require(practice.steps.reduce(0) { $0 + $1.durationSeconds } == practice.durationSeconds, "步骤时长不一致：\(practice.id)")
            try require(!practice.sourceIDs.isEmpty && Set(practice.sourceIDs).count == practice.sourceIDs.count && practice.sourceIDs.allSatisfy(sourceIDs.contains), "来源引用无效：\(practice.id)")
        }
    }
    public static var fallback: PracticeCatalog {
        PracticeCatalog(practices: [Practice(id: "sight-here", family: .sight, title: "看看此刻", subtitle: "从眼前开始", invitation: "看看眼前的一样东西", durationSeconds: 30, steps: [PracticeStep(text: "看看眼前一样东西，留意它的颜色。", durationSeconds: 10), PracticeStep(text: "留意它的形状。不必特别专注，走神后轻轻返回。", durationSeconds: 10), PracticeStep(text: "看看周围，然后继续刚才的事。随时可以结束。", durationSeconds: 10)], purpose: "从眼前的事物开始，练习注意和温和返回。", context: "适合此刻方便看看周围的时候。", sourceIDs: [], evidenceNote: "这是原创日常微练习，未单独验证效果。", closing: "带着这一点觉察，继续生活。")], sources: [])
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
