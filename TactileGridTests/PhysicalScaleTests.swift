import CoreGraphics
import XCTest
@testable import TactileGrid

final class PhysicalScaleTests: XCTestCase {
    func testOneInchEqualsPointsPerInch() {
        XCTAssertEqual(PhysicalScale.points(millimeters: 25.4, pointsPerInch: 163), 163, accuracy: 0.0001)
    }

    func testStreetIsTheSamePhysicalWidthOnDifferentIPhones() {
        let devices: [(String, CGFloat)] = [
            ("iPhone14,6", 2), // iPhone SE (3rd gen)
            ("iPhone13,1", 3), // iPhone 12 mini
            ("iPhone10,2", 3), // iPhone 8 Plus
            ("iPhone11,2", 3), // iPhone XS
            ("iPhone17,3", 3), // iPhone 16 (not in table, 3x fallback)
        ]
        var widths: [CGFloat] = []
        for (model, scale) in devices {
            let points = PhysicalScale.streetWidthPoints(displayScale: scale, modelIdentifier: model)
            let pointsPerInch = PhysicalScale.pointsPerInch(modelIdentifier: model, displayScale: scale)
            let millimeters = points / pointsPerInch * 25.4
            XCTAssertEqual(millimeters, PhysicalScale.streetWidthMillimeters, accuracy: 0.0001, model)
            widths.append(points)
        }
        // Point widths differ between devices; that is what keeps the millimetres equal.
        XCTAssertGreaterThan(Set(widths.map { Int(($0 * 10).rounded()) }).count, 1)
    }

    func testMiniNeedsMorePointsThanAStandard3xPhone() {
        let mini = PhysicalScale.streetWidthPoints(displayScale: 3, modelIdentifier: "iPhone13,1")
        let standard = PhysicalScale.streetWidthPoints(displayScale: 3, modelIdentifier: "iPhone17,3")
        XCTAssertGreaterThan(mini, standard)
    }

    func testNineMillimetresIsAtLeastTheAppleMinimumTouchTarget() {
        for scale: CGFloat in [2, 3] {
            let points = PhysicalScale.streetWidthPoints(displayScale: scale, modelIdentifier: "unknown")
            XCTAssertGreaterThanOrEqual(points, 44)
        }
    }
}
