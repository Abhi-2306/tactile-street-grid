import AVFoundation
import UIKit

/// Speech output. Abstracted so tests can check exactly what would be spoken.
@MainActor
protocol SpeechEngine: AnyObject {
    func speak(_ text: String)
    /// Stop the current utterance immediately and drop anything queued.
    func stop()
}

/// Haptic output. Abstracted so tests can check which pulses would play.
@MainActor
protocol HapticEngine: AnyObject {
    func play(_ kind: HapticKind)
}

@MainActor
final class SystemSpeechEngine: SpeechEngine {
    private let synthesizer = AVSpeechSynthesizer()

    init() {
        // .playback so speech is heard even with the ring/silent switch on silent.
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    func speak(_ text: String) {
        let utterance = AVSpeechUtterance(string: text)
        // Use the voice and rate the user picked in VoiceOver / Spoken Content settings.
        utterance.prefersAssistiveTechnologySettings = true
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }
}

@MainActor
final class SystemHapticEngine: HapticEngine {
    private let streetGenerator = UIImpactFeedbackGenerator(style: .light)
    private let intersectionGenerator = UIImpactFeedbackGenerator(style: .heavy)

    init() {
        streetGenerator.prepare()
        intersectionGenerator.prepare()
    }

    func play(_ kind: HapticKind) {
        switch kind {
        case .street:
            streetGenerator.impactOccurred(intensity: 0.7)
            streetGenerator.prepare()
        case .intersection:
            // Two heavy taps 90 ms apart: clearly stronger and a different rhythm from a street.
            let generator = intersectionGenerator
            generator.impactOccurred(intensity: 1.0)
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 90_000_000)
                generator.impactOccurred(intensity: 1.0)
                generator.prepare()
            }
        }
    }
}
