import Foundation
import Observation
#if os(iOS)
import AVFoundation
import UIKit
#endif

/// One shared audio session. Stopping a spoken cue must not silence the water.
@MainActor enum AppAudio {
    private static weak var voice: SpokenGuide?
    private static var bed = false

    static func beginVoice(_ guide: SpokenGuide) throws {
        guard voice !== guide else { return }
        try activate()
        let previous = voice
        voice = guide
        previous?.stop()
    }

    static func endVoice(_ guide: SpokenGuide) {
        guard voice === guide else { return }
        voice = nil
        releaseIfIdle()
    }

    static func interruptVoice() { voice?.stop() }
    static func beginBed() throws { try activate(); bed = true }
    static func endBed() { guard bed else { return }; bed = false; releaseIfIdle() }

    private static func activate() throws {
        guard !bed, voice == nil else { return }
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .default, options: .mixWithOthers)
        // This is not a Now Playing session. Ask iOS to cut the output at
        // disconnect, before our route-change handler can run on the main actor.
        try? session.setPrefersInterruptionOnRouteDisconnect(true)
        try session.setActive(true)
    }

    private static func releaseIfIdle() {
        guard voice == nil, !bed else { return }
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}

@MainActor @Observable
final class Soundscape: NSObject {
    var isChoosing = false
    private(set) var selection: Ambience?
    private(set) var loading = false
    private(set) var failed = false
    private(set) var interruption = 0
    // The optional end bell also works in silent sits, where the user
    // has no ambience slider. Its level follows the device volume only.
    private static let bellLevel: Float = 0.32
    var volume: Float = 0.32 {
        didSet {
            if let player, player.numberOfLoops == -1 { player.setVolume(volume, fadeDuration: 0.12) }
        }
    }
    @ObservationIgnored private var player: AVAudioPlayer?
    @ObservationIgnored private var retiring: AVAudioPlayer?
    @ObservationIgnored private var generation: Task<Void, Never>?
    @ObservationIgnored private var fade: Task<Void, Never>?
    @ObservationIgnored private var cache: [Ambience: Data] = [:]

    override init() {
        super.init()
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(handleInterruption), name: AVAudioSession.interruptionNotification, object: nil)
        center.addObserver(self, selector: #selector(handleRoute), name: AVAudioSession.routeChangeNotification, object: nil)
        for event in [AVAudioSession.mediaServicesWereLostNotification, AVAudioSession.mediaServicesWereResetNotification,
                      UIApplication.willResignActiveNotification] {
            center.addObserver(self, selector: #selector(requestInterruption), name: event, object: nil)
        }
        center.addObserver(self, selector: #selector(memoryWarning), name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
    }

    deinit { NotificationCenter.default.removeObserver(self) }

    @objc private func memoryWarning() { cache.removeAll() }
    // AVAudioSession may post on a secondary thread. Only read the notification
    // there; the players, speech queue and observable state live on MainActor.
    @objc nonisolated private func handleInterruption(_ note: Notification) {
        if note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt == AVAudioSession.InterruptionType.began.rawValue {
            requestInterruption()
        }
    }
    @objc nonisolated private func handleRoute(_ note: Notification) {
        if note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue {
            requestInterruption()
        }
    }
    @objc nonisolated private func requestInterruption() {
        Task { @MainActor [weak self] in self?.interrupt() }
    }
    private func interrupt() {
        AppAudio.interruptVoice()
        stopImmediately()
        interruption &+= 1
    }

    func choose(_ sound: Ambience?) {
        guard let sound else { stop(); return }
        guard selection != sound || failed else { return }
        generation?.cancel()
        failed = false
        selection = sound
        if let data = cache[sound] {
            install(data, looping: true)
            return
        }
        loading = true
        generation = Task { [weak self] in
            // Synthesis runs entirely off the main actor. Superseded requests never play.
            let data = await AmbientFiles.loop(sound)
            guard !Task.isCancelled, let self, self.selection == sound else { return }
            self.cache[sound] = data
            self.install(data, looping: true)
        }
    }

    func ring() {
        generation?.cancel()
        selection = nil
        failed = false
        loading = false
        generation = Task { [weak self] in
            let data = await AmbientFiles.chime()
            guard !Task.isCancelled else { return }
            self?.install(data, looping: false)
        }
    }

    private func install(_ data: Data, looping: Bool) {
        loading = false
        guard UIApplication.shared.applicationState == .active else { stopImmediately(); return }
        do {
            try AppAudio.beginBed()
            let next = try AVAudioPlayer(data: data, fileTypeHint: AVFileType.wav.rawValue)
            next.numberOfLoops = looping ? -1 : 0
            next.volume = looping ? 0 : Self.bellLevel
            guard next.prepareToPlay(), next.play() else { throw CocoaError(.fileReadUnknown) }
            retirePlayer()
            player = next
            if looping { next.setVolume(volume, fadeDuration: 0.8) }
            else {
                generation = Task { [weak self] in
                    do { try await Task.sleep(for: .seconds(4)) } catch { return }
                    guard !Task.isCancelled else { return }
                    self?.stopImmediately()
                }
            }
        } catch {
            stopImmediately()
            failed = true
        }
    }

    private func retirePlayer() {
        fade?.cancel()
        retiring?.stop()
        retiring = player
        player = nil
        retiring?.setVolume(0, fadeDuration: 0.38)
        fade = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(420)) } catch { return }
            guard !Task.isCancelled, let self else { return }
            self.retiring?.stop()
            self.retiring = nil
            if self.player == nil { AppAudio.endBed() }
        }
    }

    func stop() {
        generation?.cancel()
        selection = nil
        failed = false
        loading = false
        if player != nil { retirePlayer() }
    }
    func stopImmediately() {
        generation?.cancel()
        fade?.cancel()
        player?.stop()
        retiring?.stop()
        player = nil
        retiring = nil
        selection = nil
        loading = false
        failed = false
        AppAudio.endBed()
    }
    func reset() {
        stopImmediately()
        isChoosing = false
        volume = 0.32
    }
}

/// Render once per sound. A serial actor bounds CPU and memory during rapid switching.
private actor AmbientFiles {
    private static let worker = AmbientFiles()
    private static let rate = 24_000
    static func loop(_ sound: Ambience) async -> Data { await worker.render(sound) }
    static func chime() async -> Data { await worker.bell }

    private func render(_ sound: Ambience) -> Data {
        guard !Task.isCancelled else { return Data() }
        let samples = sound.render(sampleRate: Self.rate, seconds: 30)
        guard !Task.isCancelled else { return Data() }
        return Self.wav(samples)
    }

    private lazy var bell: Data = {
        let rate = Self.rate
        var samples = [Float]()
        for frame in 0..<(3 * rate) {
            let t = Double(frame) / Double(rate)
            let fundamental = sin(2 * Double.pi * 396 * t) * exp(-1.85 * t)
            let overtone = sin(2 * Double.pi * 799 * t) * exp(-3.0 * t)
            let envelope = min(1, (3 - t) * 5) * (1 - exp(-60 * t))
            let sample = Float((0.32 * fundamental + 0.07 * overtone) * envelope)
            samples.append(sample)
            samples.append(sample)
        }
        return Self.wav(samples)
    }()

    private static func wav(_ stereo: [Float]) -> Data {
        let size = UInt32(stereo.count * 2)
        var data = Data(capacity: Int(size) + 44)
        func append<T: FixedWidthInteger>(_ n: T) {
            withUnsafeBytes(of: n.littleEndian) { data.append(contentsOf: $0) }
        }
        data.append(contentsOf: "RIFF".utf8)
        append(size + 36)
        data.append(contentsOf: "WAVEfmt ".utf8)
        append(UInt32(16)); append(UInt16(1)); append(UInt16(2))
        append(UInt32(rate)); append(UInt32(rate * 4)); append(UInt16(4)); append(UInt16(16))
        data.append(contentsOf: "data".utf8)
        append(size)
        let pcm = stereo.map { Int16(max(-1, min($0, 1)) * 32767).littleEndian }
        pcm.withUnsafeBytes { data.append(contentsOf: $0) }
        return data
    }
}
