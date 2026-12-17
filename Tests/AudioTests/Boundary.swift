// Stand-ins for the Apple device boundary in the standalone macOS test only.
// Production playback, synthesis, speech scheduling and interruption code run unchanged.
import Foundation
final class UIApplication {
    enum State { case active, inactive }
    static let willResignActiveNotification = Notification.Name("inactive")
    static let didReceiveMemoryWarningNotification = Notification.Name("warning")
    static let shared = UIApplication()
    var applicationState = State.active
}
let AVAudioSessionInterruptionTypeKey = "type"
let AVAudioSessionRouteChangeReasonKey = "reason"
final class AVAudioSession {
    static let shared = AVAudioSession()
    static func sharedInstance() -> AVAudioSession { shared }
    static let interruptionNotification = Notification.Name("interruption")
    static let routeChangeNotification = Notification.Name("route")
    static let mediaServicesWereResetNotification = Notification.Name("reset")
    static let mediaServicesWereLostNotification = Notification.Name("lost")
    enum InterruptionType: UInt { case began = 1 }
    enum RouteChangeReason: UInt { case oldDeviceUnavailable = 2 }
    enum Category { case playback }
    enum Mode { case `default` }
    enum Options { case mixWithOthers, notifyOthersOnDeactivation }
    var active = false, interrupts = false
    func setCategory(_ c: Category, mode: Mode, options: Options) throws {}
    func setActive(_ a: Bool, options: Options? = nil) throws { active = a }
    func setPrefersInterruptionOnRouteDisconnect(_ b: Bool) throws { interrupts = b }
}
enum AVFileType: String { case wav }
final class AVAudioPlayer {
    static weak var latest: AVAudioPlayer?
    static var started = 0
    static var playing = 0
    var volume: Float = 0
    var numberOfLoops: Int = 0
    var active = false
    init(data: Data, fileTypeHint: String) throws {
        precondition([24_000 * 30 * 4 + 44, 24_000 * 3 * 4 + 44].contains(data.count))
        precondition(data.prefix(4) == Data("RIFF".utf8))
    }
    func setVolume(_ v: Float, fadeDuration: TimeInterval) { volume = v }
    func prepareToPlay() -> Bool { true }
    func play() -> Bool { Self.latest = self; active = true; Self.started += 1; Self.playing += 1; return true }
    func stop() { if active { active = false; Self.playing -= 1 } }
}
final class AVSpeechSynthesisVoice {
    static var available = true
    init?(language: String) { if !Self.available { return nil } }
}
let AVSpeechUtteranceDefaultSpeechRate: Float = 0.5
class AVSpeechUtterance {
    var voice: AVSpeechSynthesisVoice?, rate: Float = 0, volume: Float = 0
    let string: String
    init(string: String) { self.string = string }
}
protocol AVSpeechSynthesizerDelegate: AnyObject {
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance)
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance)
}
final class AVSpeechSynthesizer {
    enum Boundary { case immediate }
    weak var delegate: AVSpeechSynthesizerDelegate?
    static var history = [(AVSpeechSynthesizer,AVSpeechSynthesizerDelegate, AVSpeechUtterance)]()
    var usesApplicationAudioSession = false
    func stopSpeaking(at: Boundary) {}
    func speak(_ cue: AVSpeechUtterance) { Self.history.append((self, delegate!, cue)) }
}

@MainActor final class CompanionService {
    var ended = false
    var isActive = false
    func ensureReturn() async { isActive = true }
    func refresh() async {}
    func end() async { ended = true }
}
final class UISelectionFeedbackGenerator {
    static var count = 0
    func selectionChanged() { Self.count += 1 }
}
final class UIImpactFeedbackGenerator {
    enum Style { case soft, light }
    static var impacts = [(Style, Double)]()
    let style: Style
    init(style: Style) { self.style = style }
    func impactOccurred(intensity: Double) { Self.impacts.append((style, intensity)) }
}
