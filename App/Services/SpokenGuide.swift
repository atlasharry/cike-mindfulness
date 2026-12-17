import Foundation
import Observation
#if os(iOS)
import AVFoundation
import UIKit
#endif

/// Audio is opt-in. Keep the shared session across the silence between sentences
/// so switching cues never drops a concurrently playing soundscape.
@MainActor @Observable
final class SpokenGuide: NSObject {
    enum Spacing: Int, CaseIterable {
        case brief = 3, unhurried = 6, spacious = 14
        var title: String {
            switch self {
            case .brief: "短一些"
            case .unhurried: "适中"
            case .spacious: "多停一会儿"
            }
        }
    }

    private(set) var isPlaying = false
    private(set) var advanceRequest = 0
    var errorMessage: String?
    var spacing: Spacing = .unhurried {
        didSet { if isWaiting { scheduleNext() } }
    }
    var isWaiting: Bool {
        #if os(iOS)
        isPlaying && pending == nil && clip == nil
        #else
        isPlaying && pending == nil
        #endif
    }

    @ObservationIgnored private var synth: AVSpeechSynthesizer?
    private var pending: PendingCue?
    @ObservationIgnored private var quietGap: Task<Void, Never>?
    @ObservationIgnored private var last = false
    #if os(iOS)
    private var clip: ClipPlayer?
    #endif

    func read(_ guidance: Guidance, voice: GuideVoice = .system) {
        begin(id: guidance.clipID, words: guidance.current.spoken, final: guidance.isLast, voice: voice)
    }

    func preview(_ voice: GuideVoice) {
        begin(id: "preview", words: "给自己留一小段时间。坐得舒服一点，听听周围的声音。",
              final: true, voice: voice)
    }

    private func begin(id: String, words: String, final: Bool, voice: GuideVoice) {
        guard UIApplication.shared.applicationState == .active else { stop(); return }
        errorMessage = nil
        cancelCue()
        if !isPlaying {
            do { try AppAudio.beginVoice(self) }
            catch {
                errorMessage = "现在无法播放声音。请检查音频输出，稍后再试。"
                return
            }
            isPlaying = true
        }
        last = final
        #if os(iOS)
        if voice != .system {
            guard let url = Bundle.main.url(forResource: id, withExtension: "m4a", subdirectory: "Guides/" + voice.rawValue)
            else {
                stop()
                errorMessage = "这句引导暂不可用，可以在右上角换一个声音。"
                return
            }
            do {
                let item = try ClipPlayer(url: url, owner: self)
                clip = item
                if !item.player.play() {
                    stop()
                    errorMessage = "暂时无法播放这句话，请稍后再试。"
                }
            } catch {
                stop()
                errorMessage = "暂时无法读取这句引导。可以换一个声音。"
            }
            return
        }
        let preferred = AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language == "zh-CN" }
            .max { $0.quality.rawValue < $1.quality.rawValue }
            ?? AVSpeechSynthesisVoice(language: "zh-CN")
        #else
        let preferred = AVSpeechSynthesisVoice(language: "zh-CN")
        #endif
        guard let chosen = preferred else {
            stop()
            errorMessage = "设备上没有可用的普通话声音。可以改用内置的引导声音。"
            return
        }
        let speaker = AVSpeechSynthesizer()
        speaker.usesApplicationAudioSession = true
        synth = speaker
        let cue = AVSpeechUtterance(string: words)
        cue.voice = chosen
        cue.rate = AVSpeechUtteranceDefaultSpeechRate * 0.87
        cue.volume = 0.82
        pending = PendingCue(guide: self, utterance: cue)
        speaker.delegate = pending
        speaker.speak(cue)
    }

    #if os(iOS)
    /// A delegate belongs to a single file. Late completion of a stopped or
    /// replaced file must never skip the next sentence.
    @MainActor private final class ClipPlayer: NSObject, AVAudioPlayerDelegate {
        let player: AVAudioPlayer
        weak var owner: SpokenGuide?
        init(url: URL, owner: SpokenGuide) throws {
            player = try AVAudioPlayer(contentsOf: url)
            self.owner = owner
            super.init()
            player.delegate = self
            player.volume = 0.95
            player.prepareToPlay()
        }
        nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
            finish(flag)
        }
        nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
            finish(false)
        }
        private nonisolated func finish(_ ok: Bool) {
            Task { @MainActor [weak self] in
                guard let self, let owner, owner.clip === self else { return }
                owner.clip = nil
                if !ok { owner.errorMessage = "这句引导播放中断，可以稍后再试。" }
                if !ok || owner.last { owner.stop() }
                else { owner.scheduleNext() }
            }
        }
    }
    #endif

    /// At the end of a timed practice finish the current sentence, but do
    /// not begin another. An explicit exit or interruption still stops now.
    func finishSentence() {
        if isWaiting { stop() }
        else if isPlaying { last = true }
    }

    func stop() {
        guard isPlaying else { return }
        cancelCue()
        synth = nil
        isPlaying = false
        AppAudio.endVoice(self)
    }

    private func cancelCue() {
        quietGap?.cancel()
        quietGap = nil
        #if os(iOS)
        clip?.player.delegate = nil
        clip?.player.stop()
        clip = nil
        #endif
        guard pending != nil else { return }
        synth?.delegate = nil
        pending = nil
        synth?.stopSpeaking(at: .immediate)
        // A replacement must never enter a queue that is still being stopped.
        synth = nil
    }

    private func scheduleNext() {
        quietGap?.cancel()
        quietGap = Task { @MainActor [weak self, delay = spacing.rawValue] in
            do { try await Task.sleep(for: .seconds(delay)) } catch { return }
            guard !Task.isCancelled, let self, self.isWaiting else { return }
            self.advanceRequest += 1
        }
    }

    // A delegate belongs to exactly one cue. A late callback from a stopped
    // synthesizer cannot finish or cancel a newer cue, even on a rapid replay.
    @MainActor private final class PendingCue: NSObject, AVSpeechSynthesizerDelegate {
        weak var guide: SpokenGuide?
        let utterance: AVSpeechUtterance

        init(guide: SpokenGuide, utterance: AVSpeechUtterance) {
            self.guide = guide
            self.utterance = utterance
        }

        nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
            complete(ObjectIdentifier(utterance), cancelled: false)
        }

        nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
            complete(ObjectIdentifier(utterance), cancelled: true)
        }

        private nonisolated func complete(_ id: ObjectIdentifier, cancelled: Bool) {
            Task { @MainActor [weak self] in
                guard let self, let guide, guide.pending === self, ObjectIdentifier(utterance) == id else { return }
                guide.pending = nil
                if cancelled || guide.last { guide.stop() }
                else { guide.scheduleNext() }
            }
        }
    }
}
