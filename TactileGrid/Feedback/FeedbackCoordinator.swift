import Combine

/// Turns finger locations into haptics and speech.
///
/// Speech never queues: every new announcement first stops whatever is playing, and moving off
/// every street stops speech too. So after a fast swipe across several streets only the street
/// currently under the finger is heard; older names cannot pile up and play late.
@MainActor
final class FeedbackCoordinator: ObservableObject {
    /// What is under the finger now. Drives the highlight on screen.
    @Published private(set) var current: HitResult = .none

    /// When false, haptics still play but nothing is spoken.
    var speechEnabled = true {
        didSet {
            if !speechEnabled {
                speech.stop()
            }
        }
    }

    private var policy = AnnouncementPolicy()
    private let speech: SpeechEngine
    private let haptics: HapticEngine

    init(speech: SpeechEngine, haptics: HapticEngine) {
        self.speech = speech
        self.haptics = haptics
    }

    convenience init() {
        self.init(speech: SystemSpeechEngine(), haptics: SystemHapticEngine())
    }

    func fingerMoved(to result: HitResult) {
        if current != result {
            current = result
        }

        switch policy.decide(result) {
        case .nothing:
            break
        case .silence:
            speech.stop()
        case .announce(let kind, let text):
            haptics.play(kind)
            speech.stop()
            if speechEnabled {
                speech.speak(text)
            }
        }
    }

    func fingerLifted() {
        policy.reset()
        if current != .none {
            current = .none
        }
    }

    /// Highlights a location without any haptic or speech. Only used to stage the CI screenshot.
    func showWithoutFeedback(_ result: HitResult) {
        current = result
    }
}
