/// The two haptic patterns the app plays.
enum HapticKind: Equatable {
    /// A single light pulse.
    case street
    /// A double heavy pulse: stronger and distinct from a street.
    case intersection
}

/// What should happen after the finger moves.
enum FeedbackDecision: Equatable {
    /// Nothing changed that the user needs to hear or feel.
    case nothing
    /// The finger left every street: cut off any speech, no haptic.
    case silence
    /// The finger entered a new street or intersection.
    case announce(HapticKind, String)
}

/// Pure decision logic: given the previous and new location under the finger, decide what to
/// play. It holds no timers and no audio, so it is fully unit testable.
struct AnnouncementPolicy {
    private(set) var current: HitResult = .none

    mutating func decide(_ next: HitResult) -> FeedbackDecision {
        let previous = current
        current = next

        guard next != previous else {
            return .nothing
        }

        switch next {
        case .none:
            return .silence
        case .street(let street):
            // Sliding out of an intersection back onto a street that was part of it: the finger
            // never left that street, so do not repeat its name.
            if case .intersection = previous, previous.streets.contains(street) {
                return .nothing
            }
            return .announce(.street, street.name)
        case .intersection(let horizontal, let vertical):
            return .announce(.intersection, "\(horizontal.name) and \(vertical.name)")
        }
    }

    /// Call when the finger lifts, so touching the same street again announces it again.
    mutating func reset() {
        current = .none
    }
}
