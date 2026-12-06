import XCTest
@testable import TactileGrid

/// Behaves like AVSpeechSynthesizer: `speak` enqueues, `stop` empties the queue.
/// `queue` is what would still be heard; `spoken` is every utterance ever started.
@MainActor
final class MockSpeechEngine: SpeechEngine {
    private(set) var queue: [String] = []
    private(set) var spoken: [String] = []

    func speak(_ text: String) {
        queue.append(text)
        spoken.append(text)
    }

    func stop() {
        queue.removeAll()
    }
}

@MainActor
final class MockHapticEngine: HapticEngine {
    private(set) var played: [HapticKind] = []

    func play(_ kind: HapticKind) {
        played.append(kind)
    }
}

final class SpeechDecisionTests: XCTestCase {
    private let map = StreetMap.demo

    private func street(_ name: String) -> HitResult {
        guard let street = map.street(named: name) else {
            fatalError("No street named \(name)")
        }
        return .street(street)
    }

    private func intersection(_ horizontal: String, _ vertical: String) -> HitResult {
        guard let h = map.street(named: horizontal), let v = map.street(named: vertical) else {
            fatalError("Unknown street")
        }
        return .intersection(horizontal: h, vertical: v)
    }

    @MainActor
    private func makeCoordinator() -> (FeedbackCoordinator, MockSpeechEngine, MockHapticEngine) {
        let speech = MockSpeechEngine()
        let haptics = MockHapticEngine()
        return (FeedbackCoordinator(speech: speech, haptics: haptics), speech, haptics)
    }

    @MainActor
    func testNameIsNotRepeatedWhileStayingOnOneStreet() {
        let (coordinator, speech, haptics) = makeCoordinator()

        for _ in 0..<30 {
            coordinator.fingerMoved(to: street("Oak Street"))
        }

        XCTAssertEqual(speech.spoken, ["Oak Street"])
        XCTAssertEqual(haptics.played, [.street])
    }

    @MainActor
    func testOnlyLatestStreetIsLeftToPlayAfterFastMovement() {
        let (coordinator, speech, haptics) = makeCoordinator()

        // A fast vertical swipe down 1st-to-2nd Avenue gap crosses four streets in a fraction of a second.
        coordinator.fingerMoved(to: street("Oak Street"))
        coordinator.fingerMoved(to: .none)
        coordinator.fingerMoved(to: street("Maple Street"))
        coordinator.fingerMoved(to: .none)
        coordinator.fingerMoved(to: street("Pine Street"))
        coordinator.fingerMoved(to: .none)
        coordinator.fingerMoved(to: street("Elm Street"))

        XCTAssertEqual(speech.queue, ["Elm Street"], "Older names must not stay queued")
        XCTAssertEqual(haptics.played, [.street, .street, .street, .street])
    }

    @MainActor
    func testDirectJumpBetweenStreetsInterruptsTheOlderName() {
        let (coordinator, speech, _) = makeCoordinator()

        coordinator.fingerMoved(to: street("Oak Street"))
        coordinator.fingerMoved(to: intersection("Oak Street", "1st Avenue"))
        coordinator.fingerMoved(to: street("1st Avenue"))

        XCTAssertEqual(speech.queue, ["Oak Street and 1st Avenue"])
    }

    @MainActor
    func testOffEveryStreetStopsSpeechAndPlaysNoHaptic() {
        let (coordinator, speech, haptics) = makeCoordinator()

        coordinator.fingerMoved(to: street("Oak Street"))
        coordinator.fingerMoved(to: .none)
        coordinator.fingerMoved(to: .none)

        XCTAssertEqual(speech.queue, [])
        XCTAssertEqual(haptics.played, [.street])
    }

    @MainActor
    func testIntersectionUsesStrongerHapticAndSpeaksBothNames() {
        let (coordinator, speech, haptics) = makeCoordinator()

        coordinator.fingerMoved(to: intersection("Oak Street", "2nd Avenue"))

        XCTAssertEqual(speech.spoken, ["Oak Street and 2nd Avenue"])
        XCTAssertEqual(haptics.played, [.intersection])
    }

    @MainActor
    func testSlidingAlongAStreetThroughAnIntersectionDoesNotRepeatTheStreetName() {
        let (coordinator, speech, haptics) = makeCoordinator()

        coordinator.fingerMoved(to: street("Oak Street"))
        coordinator.fingerMoved(to: intersection("Oak Street", "1st Avenue"))
        coordinator.fingerMoved(to: street("Oak Street"))

        XCTAssertEqual(speech.spoken, ["Oak Street", "Oak Street and 1st Avenue"])
        XCTAssertEqual(haptics.played, [.street, .intersection])
    }

    @MainActor
    func testSpeechOffKeepsHaptics() {
        let (coordinator, speech, haptics) = makeCoordinator()
        coordinator.speechEnabled = false

        coordinator.fingerMoved(to: street("Oak Street"))
        coordinator.fingerMoved(to: intersection("Oak Street", "1st Avenue"))

        XCTAssertEqual(speech.spoken, [])
        XCTAssertEqual(haptics.played, [.street, .intersection])
    }

    @MainActor
    func testTouchingTheSameStreetAgainAfterLiftingAnnouncesItAgain() {
        let (coordinator, speech, _) = makeCoordinator()

        coordinator.fingerMoved(to: street("Oak Street"))
        coordinator.fingerLifted()
        coordinator.fingerMoved(to: street("Oak Street"))

        XCTAssertEqual(speech.spoken, ["Oak Street", "Oak Street"])
    }
}
