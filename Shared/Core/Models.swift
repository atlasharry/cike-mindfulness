import Foundation

public enum PracticeFamily: String, Codable, CaseIterable, Sendable, Identifiable {
    case hands, feet, sound, sight, breath, emotion
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .hands: "双手"
        case .feet: "脚下"
        case .sound: "声音"
        case .sight: "目光"
        case .breath: "呼吸"
        case .emotion: "心绪"
        }
    }
    public var symbol: String {
        switch self {
        case .hands: "hand.raised"
        case .feet: "figure.stand"
        case .sound: "waveform"
        case .sight: "eye"
        case .breath: "wind"
        case .emotion: "heart"
        }
    }
    public var invitation: String {
        switch self {
        case .hands: "感受双手此刻的接触"
        case .feet: "留意脚下的支撑"
        case .sound: "听见身边的一点声音"
        case .sight: "看看眼前的形状与颜色"
        case .breath: "留意一次自然呼吸"
        case .emotion: "给此刻的心绪一点空间"
        }
    }
}

public struct PracticeStep: Codable, Hashable, Sendable {
    public let text: String
    public init(text: String) { self.text = text }
}

public struct Practice: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public let family: PracticeFamily
    public let title: String
    public let subtitle: String
    public let invitation: String
    public let homeText: String?
    public let anchorText: String
    public let supportText: String
    public let steps: [PracticeStep]
    public let purpose: String
    public let context: String
    public let sourceIDs: [String]
    public let evidenceNote: String
    public let closing: String
    public init(id: String, family: PracticeFamily, title: String, subtitle: String, invitation: String, anchorText: String, supportText: String, steps: [PracticeStep], purpose: String, context: String, sourceIDs: [String], evidenceNote: String, closing: String, homeText: String? = nil) {
        self.id = id
        self.family = family
        self.title = title
        self.subtitle = subtitle
        self.invitation = invitation
        self.homeText = homeText
        self.anchorText = anchorText
        self.supportText = supportText
        self.steps = steps
        self.purpose = purpose
        self.context = context
        self.sourceIDs = sourceIDs
        self.evidenceNote = evidenceNote
        self.closing = closing
    }
}

public struct SourceReference: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public let kind: String
    public let title: String
    public let author: String
    public let year: String
    public let url: String
    public let summary: String
    public let limitation: String
    public init(id: String, kind: String, title: String, author: String, year: String, url: String, summary: String, limitation: String) {
        self.id = id
        self.kind = kind
        self.title = title
        self.author = author
        self.year = year
        self.url = url
        self.summary = summary
        self.limitation = limitation
    }
}
