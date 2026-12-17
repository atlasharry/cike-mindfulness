import Foundation

/// Navigation is local to the current visit. Nothing advances while the reader is silent.
public struct Guidance: Sendable {
    public struct Cue: Equatable, Sendable {
        public let text: String
        public let support: String
        public var spoken: String {
            support.isEmpty ? text : text + " " + support
        }
    }

    public let practiceID: String
    public var clipID: String { "\(practiceID)-\(index)" }
    public let cues: [Cue]
    public private(set) var index = 0
    public var current: Cue { cues[index] }
    public var isFirst: Bool { index == 0 }
    public var isLast: Bool { index == cues.count - 1 }

    public init(practice: Practice) {
        practiceID = practice.id
        cues = [Cue(text: practice.anchorText, support: practice.supportText)]
            + practice.steps.map { Cue(text: $0.text, support: "") }
            + [Cue(text: practice.closing, support: "")]
    }

    public mutating func go(to position: Int) {
        guard cues.indices.contains(position) else { return }
        index = position
    }
    public mutating func advance() { go(to: index + 1) }
    public mutating func back() { go(to: index - 1) }
    public mutating func restart() { index = 0 }
}
