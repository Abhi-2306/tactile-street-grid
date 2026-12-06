import CoreGraphics
import XCTest
@testable import TactileGrid

/// Map is 390 x 600 points with 54-point streets.
/// Horizontal centre lines: y = 75 (Oak), 225 (Maple), 375 (Pine), 525 (Elm).
/// Vertical centre lines:   x = 65 (1st), 195 (2nd), 325 (3rd).
final class HitTestingTests: XCTestCase {
    private let map = StreetMap.demo
    private let size = CGSize(width: 390, height: 600)
    private let width: CGFloat = 54

    private func street(_ name: String) -> Street {
        guard let street = map.street(named: name) else {
            fatalError("No street named \(name)")
        }
        return street
    }

    private func hit(_ x: CGFloat, _ y: CGFloat, current: HitResult = .none, hysteresis: CGFloat = 0) -> HitResult {
        map.hitTest(CGPoint(x: x, y: y), in: size, streetWidth: width, current: current, hysteresis: hysteresis)
    }

    func testPointOnHorizontalStreetReturnsThatStreet() {
        XCTAssertEqual(hit(10, 75), .street(street("Oak Street")))
        XCTAssertEqual(hit(130, 530), .street(street("Elm Street")))
    }

    func testPointOnVerticalStreetReturnsThatStreet() {
        XCTAssertEqual(hit(195, 150), .street(street("2nd Avenue")))
        XCTAssertEqual(hit(330, 590), .street(street("3rd Avenue")))
    }

    func testPointOnCrossingReturnsIntersectionWithBothNames() {
        let result = hit(195, 75)
        XCTAssertEqual(result, .intersection(horizontal: street("Oak Street"), vertical: street("2nd Avenue")))
        XCTAssertEqual(result.spokenText, "Oak Street and 2nd Avenue")
    }

    func testPointBetweenStreetsReturnsNothing() {
        XCTAssertEqual(hit(130, 150), .none)
        XCTAssertEqual(hit(260, 450), .none)
    }

    func testPointOutsideMapReturnsNothing() {
        XCTAssertEqual(hit(-1, 75), .none)
        XCTAssertEqual(hit(10, 601), .none)
    }

    func testStreetEdgeIsInsideAndJustBeyondIsOutside() {
        XCTAssertEqual(hit(10, 75 + 27), .street(street("Oak Street")))
        XCTAssertEqual(hit(10, 75 + 27.5), .none)
    }

    func testHysteresisKeepsTheCurrentStreetNearItsEdge() {
        let oak = HitResult.street(street("Oak Street"))
        XCTAssertEqual(hit(10, 75 + 30), .none)
        XCTAssertEqual(hit(10, 75 + 30, current: oak, hysteresis: 4), oak)
        XCTAssertEqual(hit(10, 75 + 32, current: oak, hysteresis: 4), .none)
    }
}
