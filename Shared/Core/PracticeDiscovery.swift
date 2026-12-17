import Foundation

/// A temporary choice on Home, never part of preferences, visits or widget URLs.
public enum Feeling: String, CaseIterable, Identifiable, Sendable {
    case tense, scattered, tired, restless, calm
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .tense: "紧绷"
        case .scattered: "走神"
        case .tired: "疲惫"
        case .restless: "烦乱"
        case .calm: "平静"
        }
    }

    /// Start with something concrete. Later choices change the sense or broaden attention.
    public var suggestions: [String] {
        switch self {
        case .tense: ["hands-weight", "feet-ground", "breath-rest", "sight-space", "sound-near", "emotion-kindness"]
        case .scattered: ["sight-edge", "breath-return", "hands-scroll", "sound-return", "feet-pressure", "emotion-next"]
        case .tired: ["sight-window", "hands-move", "feet-scan", "breath-arrival", "sound-gap", "emotion-pleasant"]
        case .restless: ["emotion-weather", "feet-ground", "hands-message", "sound-layers", "sight-room", "breath-speech", "emotion-room"]
        case .calm: ["breath-place", "sight-detail", "sound-open", "hands-cup", "feet-shoes", "emotion-pleasant", "breath-sound"]
        }
    }

    fileprivate var searchTerms: String {
        switch self {
        case .tense: "紧张 焦虑 不安 压力 解压 放松 担心 害怕 紧张感"
        case .scattered: "专注力 注意力 集中 分心 心不在焉 走神了 静不下心"
        case .tired: "疲劳 劳累 好累 很累 困倦 犯困 休息 没精神"
        case .restless: "烦躁 心烦 烦恼 生气 愤怒 难过 委屈 心情不好 内耗"
        case .calm: "放空 安静 宁静 静心 开心 愉快 舒服"
        }
    }
}

/// Shortlists for recognizable transitions. The same practice can serve several moments.
public enum Occasion: String, CaseIterable, Identifiable, Sendable {
    case morning, work, meal, exercise, arrival, evening, reply, waiting, breakTime, afterMeeting
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .morning: "起床"
        case .work: "工作学习"
        case .meal: "吃饭"
        case .exercise: "运动"
        case .arrival: "通勤"
        case .evening: "睡前"
        case .reply: "回消息"
        case .waiting: "等候"
        case .breakTime: "午休"
        case .afterMeeting: "散会"
        }
    }

    public var suggestions: [String] {
        switch self {
        case .morning: ["sight-first", "hands-cup", "breath-arrival", "feet-ground", "sound-near", "emotion-pleasant", "feet-shoes", "breath-place"]
        case .work: ["breath-begin", "sight-edge", "feet-pressure", "hands-move", "sound-rhythm", "emotion-next", "hands-contact", "sight-color", "feet-shift"]
        case .waiting: ["hands-wait", "sight-loading", "feet-queue", "emotion-wait", "sound-wait", "breath-wait"]
        case .afterMeeting: ["sound-meeting", "hands-meeting", "emotion-meeting", "feet-meeting", "breath-meeting", "sight-meeting"]
        case .reply: ["hands-message", "sound-return", "emotion-name", "breath-speech", "feet-ground", "emotion-kindness", "sight-edge"]
        case .exercise: ["feet-exercise", "breath-exercise", "hands-exercise", "sound-exercise", "sight-exercise", "emotion-exercise"]
        case .meal: ["hands-meal", "sight-meal", "breath-meal", "sound-meal", "feet-meal", "emotion-meal"]
        case .breakTime: ["sight-window", "breath-rest", "hands-weight", "sound-gap", "feet-scan", "sight-detail", "emotion-pleasant", "breath-sound"]
        case .arrival: ["feet-commute", "sight-room", "sound-layers", "breath-arrival", "hands-seam", "sight-space", "emotion-weather", "sound-open"]
        case .evening: ["sound-night", "feet-bed", "emotion-tomorrow", "breath-return", "hands-scroll", "emotion-room", "sight-space"]
        }
    }

    fileprivate var searchTerms: String {
        switch self {
        case .morning: "清晨醒来 清晨 早晨 早上 起床 晨起 早安 早起 新的一天"
        case .work: "开始工作 工作 办公 工位 上班 开工 学习 自习 会议 开会 考试"
        case .waiting: "等一等 等 等待 等候 排队 等车 等消息 等电梯 加载 刷新 上传 下载 编译 渲染 等人 等回复 等页面 等页面打开"
        case .afterMeeting: "散会以后 散会 会后 会议结束 开完会 刚开完会 打完电话 挂电话 通话结束 汇报完 下课 线上会议 视频会议 开会后"
        case .reply: "回复消息 回消息 回信息 回复信息 聊天 微信 短信 社交 沟通"
        case .exercise: "运动 运动前后 运动前 运动后 跑步 跑完 锻炼 散步 健身 训练 瑜伽 跑步后 健身后 拉伸 走路"
        case .meal: "吃饭 坐下吃饭 饭前 开饭 餐桌 用餐 早餐 午餐 晚餐 早饭 午饭 晚饭 食堂 餐前 吃东西"
        case .breakTime: "午后小憩 小憩 午休 午睡 歇一歇 休息一会儿 课间 中午 下午 工作间隙 午休放松"
        case .arrival: "通勤到站 到站 通勤 坐车 乘车 地铁 公交 候车 等车 到家 下班 回家 上班路上"
        case .evening: "睡前放下 睡前 睡觉 睡不着 失眠 助眠 入睡 睡眠 睡前放松 晚安 夜晚 晚上 临睡前"
        }
    }
}

private extension PracticeFamily {
    var searchTerms: String {
        switch self {
        case .hands: "手指 手心 手部 触觉 触感 触碰"
        case .feet: "双脚 脚底 脚掌 足底 双足 落地 扎根"
        case .sound: "听觉 聆听 听力 听声音 耳朵"
        case .sight: "视觉 视线 眼睛 看见 观察"
        case .breath: "气息 吸气 呼气 自然呼吸 正念呼吸 呼吸练习"
        case .emotion: "情绪 心情 感受 心理 情绪管理"
        }
    }
}

extension PracticeCatalog {
    /// The same order applies to the library and a swipe on Home. Adjacent
    /// recommendations change sense even if the source JSON is grouped.
    public var readingOrder: [Practice] {
        let groups = availableFamilies.map(practices(in:))
        return (0..<(groups.map(\.count).max() ?? 0)).flatMap { index in
            groups.compactMap { $0.indices.contains(index) ? $0[index] : nil }
        }
    }

    public func suggestions(for feeling: Feeling?) -> [Practice] {
        let choices = feeling?.suggestions.compactMap(practice(id:)) ?? []
        return choices.isEmpty ? readingOrder : choices
    }

    // Chinese searches rarely include spaces. Only split a known situation
    // plus a known sense, so titles and arbitrary prose stay intact.
    private static let senseTerms: [String: PracticeFamily] = {
        var result: [String: PracticeFamily] = [:]
        for family in PracticeFamily.allCases {
            result[family.title] = family
            for term in family.searchTerms.split(separator: " ") { result[String(term)] = family }
        }
        return result
    }()
    private static let contextTerms: [String: Set<String>] = {
        var result: [String: Set<String>] = [:]
        func register(_ title: String, _ aliases: String, _ ids: [String]) {
            for term in [title] + aliases.split(separator: " ").map(String.init) {
                result[term, default: []].formUnion(ids)
            }
        }
        for moment in Occasion.allCases { register(moment.title, moment.searchTerms, moment.suggestions) }
        for mood in Feeling.allCases { register(mood.title, mood.searchTerms, mood.suggestions) }
        return result
    }()

    private static func terms(_ token: Substring) -> [String] {
        let term = String(token)
        guard senseTerms[term] == nil, contextTerms[term] == nil else { return [term] }
        for i in token.indices.dropFirst().prefix(6) {
            let left = String(token[..<i])
            guard contextTerms[left] != nil || senseTerms[left] != nil else { continue }
            let right = String(token[i...])
            if (contextTerms[left] != nil && senseTerms[right] != nil)
                || (senseTerms[left] != nil && contextTerms[right] != nil) {
                return [left, right]
            }
        }
        return [term]
    }

    public func matching(_ query: String, in practices: [Practice]) -> [Practice] {
        let words = query.split { $0.isWhitespace || $0.isPunctuation }.flatMap(Self.terms)
        guard !words.isEmpty else { return practices }
        // A known sense is an explicit filter. For example, a passing mention of
        // closing your eyes does not turn a breathing exercise into a sight exercise.
        let senses = words.compactMap { Self.senseTerms[$0] }
        let contexts = words.compactMap { Self.contextTerms[$0] }
        let freeText = words.filter { Self.senseTerms[$0] == nil && Self.contextTerms[$0] == nil }
        return practices.filter { item in
            guard senses.allSatisfy({ $0 == item.family }),
                  contexts.allSatisfy({ $0.contains(item.id) }) else { return false }
            guard !freeText.isEmpty else { return true }
            let text = [item.title, item.subtitle, item.invitation, item.family.title,
                        item.anchorText, item.homeText ?? "", item.context].joined(separator: " ")
            return freeText.allSatisfy { text.localizedStandardContains($0) }
        }
    }

    // Each row is one local day. Columns start at 00, 06, 12 and 18. The same
    // rotation drives Home, widgets and Live Activities, even across time-zone changes.
    static let dailyChoices = [
        ["feet-bed",         "sight-first",      "hands-weight",  "emotion-weather"],
        ["emotion-kindness", "hands-cup",        "sound-return",  "sight-space"],
        ["hands-seam",       "sound-near",       "feet-shift",    "emotion-name"],
        ["breath-place",     "sight-window",     "hands-move",    "feet-commute"],
        ["sound-night",      "feet-ground",      "emotion-next",  "breath-meal"],
        ["hands-contact",    "breath-begin",     "sight-edge",    "sound-layers"],
        ["breath-sound",     "sight-color",      "feet-scan",     "emotion-room"],
        ["hands-scroll",     "feet-pressure",    "breath-speech", "sound-meal"],
        ["sound-open",       "breath-arrival",   "sight-detail",  "hands-contact"],
        ["breath-return",    "emotion-pleasant", "hands-message", "feet-ground"],
        ["emotion-tomorrow", "sight-room",       "sound-rhythm",  "breath-place"],
        ["sound-gap",        "feet-shoes",       "breath-rest",   "hands-seam"],
        ["breath-place",     "hands-wait",       "sound-meeting", "emotion-wait"],
        ["feet-bed",         "sight-loading",    "hands-meeting", "breath-wait"],
        ["sound-night",      "feet-queue",       "emotion-meeting", "sight-meeting"],
        ["breath-return",    "feet-meal",        "sight-detail",  "sound-open"],
        ["hands-scroll",     "sight-first",      "emotion-meal",  "breath-place"],
        ["sound-gap",        "emotion-pleasant", "hands-meal",    "feet-commute"],
        ["feet-bed",         "breath-arrival",   "hands-move",    "sight-meal"],
        ["emotion-kindness", "hands-exercise",  "feet-exercise",  "sound-exercise"],
        ["hands-seam",       "sight-exercise",  "breath-exercise","emotion-exercise"],
        ["emotion-room",     "sound-wait",       "feet-meeting",  "breath-meeting"]
    ]
}

extension PracticeFamily {
    /// These appear only during a deliberate hold on the home artwork.
    var duringTouch: String {
        switch self {
        case .hands: "指尖停一停，看两边轻轻向内合拢。"
        case .feet: "向一旁轻轻推，看看重心移向哪里。"
        case .sound: "手停在这里，听一听周围的声音。"
        case .sight: "慢慢挪动指尖，看光从哪里透出来。"
        case .breath: "沿花瓣轻轻滑过，呼吸照常来去。"
        case .emotion: "让指尖沿着弯曲的地方慢慢走。"
        }
    }

    /// The invitation after releasing the surface leads back out of the screen.
    var afterTouch: String {
        switch self {
        case .hands: "松开后，指腹还留着一点暖意吗？"
        case .feet: "手指松开了，脚下还被什么托着？"
        case .sound: "手指离开时，你听见了什么？"
        case .sight: "把目光移远一点，看看身边的颜色。"
        case .breath: "松开手，感觉一下此刻自然的呼吸。"
        case .emotion: "再看看心里，刚才的念头还在吗？"
        }
    }
}
