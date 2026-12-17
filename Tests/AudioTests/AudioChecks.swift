import Foundation
@main enum Checks {
    @MainActor static func main() async throws {
        try await checkReset()
        let sound = Soundscape()
        let voice = SpokenGuide()
        let session = AVAudioSession.shared
        var guide = Guidance(practice: PracticeCatalog.fallback.practices[0])
        voice.read(guide)
        let (s1, events1, cue1) = AVSpeechSynthesizer.history.last!
        guide.advance()
        voice.read(guide)
        let (s2, events2, cue2) = AVSpeechSynthesizer.history.last!
        events1.speechSynthesizer(s1, didCancel: cue1)
        events1.speechSynthesizer(s1, didFinish: cue1)
        try await Task.sleep(for: .milliseconds(30))
        precondition(voice.isPlaying && !voice.isWaiting && session.active && session.interrupts)
        events2.speechSynthesizer(s2, didFinish: cue2)
        try await Task.sleep(for: .milliseconds(30))
        precondition(voice.isWaiting)
        for scene in Ambience.allCases { sound.choose(scene) }
        try await Task.sleep(for: .milliseconds(600))
        precondition(sound.selection == .forest && !sound.loading && AVAudioPlayer.playing == 1 && AVAudioPlayer.started == 1)
        voice.stop()
        precondition(session.active)
        voice.read(guide)
        let other = SpokenGuide()
        other.read(guide)
        precondition(!voice.isPlaying && other.isPlaying && session.active)
        let (s3, events3, cue3) = AVSpeechSynthesizer.history.last!
        events3.speechSynthesizer(s3, didFinish: cue3)
        try await Task.sleep(for: .milliseconds(30))
        other.spacing = .brief
        precondition(other.isWaiting)
        await Task.detached {
            NotificationCenter.default.post(name: AVAudioSession.routeChangeNotification, object: nil,
                userInfo: [AVAudioSessionRouteChangeReasonKey: NSNumber(value: 2)])
        }.value
        try await Task.sleep(for: .milliseconds(30))
        precondition(!session.active && sound.selection == nil && !other.isPlaying && AVAudioPlayer.playing == 0)
        sound.choose(.forest)
        sound.stop()
        sound.choose(.forest)
        try await Task.sleep(for: .milliseconds(500))
        precondition(session.active && AVAudioPlayer.playing == 1)
        voice.read(guide)
        sound.stop()
        try await Task.sleep(for: .milliseconds(500))
        precondition(session.active && AVAudioPlayer.playing == 0 && voice.isPlaying)
        NotificationCenter.default.post(name: AVAudioSession.interruptionNotification, object: nil,
                userInfo: [AVAudioSessionInterruptionTypeKey: NSNumber(value: 1)])
        try await Task.sleep(for: .milliseconds(30))
        precondition(!session.active && !voice.isPlaying)
        voice.read(guide)
        NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
        try await Task.sleep(for: .milliseconds(30))
        precondition(!voice.isPlaying)
        // An explicitly enabled end bell must work even in a silent sit
        // after a previous visit muted only the ambient sound.
        sound.volume = 0
        sound.ring()
        try await Task.sleep(for: .milliseconds(60))
        precondition(session.active && AVAudioPlayer.playing == 1)
        let bell = AVAudioPlayer.latest!
        let level = bell.volume
        precondition(bell.numberOfLoops == 0 && level > 0, "Muted ambience silenced the end bell")
        sound.volume = 0.15
        precondition(bell.volume == level, "The ambience slider changed the end bell")
        sound.choose(.forest)
        precondition(AVAudioPlayer.latest?.volume == 0.15)
        sound.volume = 0
        precondition(AVAudioPlayer.latest?.volume == 0)
        try await Task.sleep(for: .seconds(4.2))
        precondition(AVAudioPlayer.playing == 1 && session.active && other.advanceRequest == 0)
        sound.stopImmediately()
        AVSpeechSynthesisVoice.available = false
        voice.read(guide)
        precondition(!voice.isPlaying && voice.errorMessage != nil && !session.active)
        AVSpeechSynthesisVoice.available = true
        guide.go(to: guide.cues.count - 1)
        voice.read(guide)
        let (s4, events4, cue4) = AVSpeechSynthesizer.history.last!
        precondition(cue4.string == guide.current.text && guide.isLast)
        events4.speechSynthesizer(s4, didFinish: cue4)
        try await Task.sleep(for: .milliseconds(30))
        precondition(!voice.isPlaying && voice.errorMessage == nil && !session.active)
        // A real brief gap produces one request; a late callback on the old
        // delegate cannot advance it a second time or interrupt the new cue.
        guide.restart()
        voice.spacing = .brief
        voice.read(guide)
        let (s5, events5, cue5) = AVSpeechSynthesizer.history.last!
        precondition(cue5.string == guide.current.spoken)
        events5.speechSynthesizer(s5, didFinish: cue5)
        try await Task.sleep(for: .milliseconds(80))
        precondition(voice.isWaiting && voice.advanceRequest == 0)
        for _ in 0..<55 where voice.advanceRequest == 0 { try await Task.sleep(for: .milliseconds(100)) }
        precondition(voice.advanceRequest == 1 && voice.isWaiting)
        guide.advance()
        voice.read(guide)
        events5.speechSynthesizer(s5, didCancel: cue5)
        try await Task.sleep(for: .milliseconds(40))
        precondition(voice.isPlaying && !voice.isWaiting && voice.advanceRequest == 1)
        voice.stop()
        precondition(!session.active)
        print("All audio lifecycle checks passed using simulated audio devices.")
    }
}
