import CoreGraphics

/// Which way a street runs across the map.
enum StreetAxis: Hashable {
    case horizontal
    case vertical
}

struct Street: Identifiable, Hashable {
    let name: String
    let axis: StreetAxis
    /// Centre line as a fraction (0...1) of the map height (horizontal streets)
    /// or of the map width (vertical streets).
    let position: CGFloat

    var id: String { name }
}

/// What is under the finger.
enum HitResult: Equatable {
    case none
    case street(Street)
    case intersection(horizontal: Street, vertical: Street)

    /// The text to speak for this location, or nil when off every street.
    var spokenText: String? {
        switch self {
        case .none:
            return nil
        case .street(let street):
            return street.name
        case .intersection(let horizontal, let vertical):
            return "\(horizontal.name) and \(vertical.name)"
        }
    }

    /// The streets the finger is currently on (0, 1 or 2).
    var streets: [Street] {
        switch self {
        case .none:
            return []
        case .street(let street):
            return [street]
        case .intersection(let horizontal, let vertical):
            return [horizontal, vertical]
        }
    }
}

/// A grid of named streets. Geometry is resolution independent: street centre lines are
/// fractions of the map size, and the street width (in points) is passed in, so the same
/// model drives drawing and hit testing.
struct StreetMap {
    let streets: [Street]

    var horizontalStreets: [Street] { streets.filter { $0.axis == .horizontal } }
    var verticalStreets: [Street] { streets.filter { $0.axis == .vertical } }

    /// Four horizontal and three vertical streets, spaced evenly. A portrait phone is taller
    /// than it is wide, so it gets one more horizontal street.
    static let demo = StreetMap(streets: [
        Street(name: "Oak Street", axis: .horizontal, position: 1.0 / 8.0),
        Street(name: "Maple Street", axis: .horizontal, position: 3.0 / 8.0),
        Street(name: "Pine Street", axis: .horizontal, position: 5.0 / 8.0),
        Street(name: "Elm Street", axis: .horizontal, position: 7.0 / 8.0),
        Street(name: "1st Avenue", axis: .vertical, position: 1.0 / 6.0),
        Street(name: "2nd Avenue", axis: .vertical, position: 3.0 / 6.0),
        Street(name: "3rd Avenue", axis: .vertical, position: 5.0 / 6.0),
    ])

    func street(named name: String) -> Street? {
        streets.first { $0.name == name }
    }

    /// Centre line of a street in points: a y value for horizontal streets, an x value for vertical ones.
    func centerLine(of street: Street, in size: CGSize) -> CGFloat {
        switch street.axis {
        case .horizontal:
            return street.position * size.height
        case .vertical:
            return street.position * size.width
        }
    }

    /// The rectangle a street occupies. Streets run the full width or height of the map.
    func rect(for street: Street, in size: CGSize, streetWidth: CGFloat) -> CGRect {
        let center = centerLine(of: street, in: size)
        switch street.axis {
        case .horizontal:
            return CGRect(x: 0, y: center - streetWidth / 2, width: size.width, height: streetWidth)
        case .vertical:
            return CGRect(x: center - streetWidth / 2, y: 0, width: streetWidth, height: size.height)
        }
    }

    /// Returns the street, intersection or nothing under `point`.
    ///
    /// - Parameters:
    ///   - current: what the finger was on before this point.
    ///   - hysteresis: extra points of tolerance on each side for streets in `current`, so a
    ///     finger wobbling on the edge of a street does not flicker off and on.
    func hitTest(
        _ point: CGPoint,
        in size: CGSize,
        streetWidth: CGFloat,
        current: HitResult = .none,
        hysteresis: CGFloat = 0
    ) -> HitResult {
        guard point.x >= 0, point.y >= 0, point.x <= size.width, point.y <= size.height else {
            return .none
        }
        let held = current.streets

        func isOn(_ street: Street) -> Bool {
            let halfWidth = streetWidth / 2 + (held.contains(street) ? hysteresis : 0)
            let coordinate = street.axis == .horizontal ? point.y : point.x
            return abs(coordinate - centerLine(of: street, in: size)) <= halfWidth
        }

        let horizontal = horizontalStreets.first(where: isOn)
        let vertical = verticalStreets.first(where: isOn)

        switch (horizontal, vertical) {
        case let (horizontal?, vertical?):
            return .intersection(horizontal: horizontal, vertical: vertical)
        case let (horizontal?, nil):
            return .street(horizontal)
        case let (nil, vertical?):
            return .street(vertical)
        case (nil, nil):
            return .none
        }
    }
}
