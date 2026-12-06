import CoreGraphics
import Foundation

/// Converts physical millimetres to SwiftUI points for the current iPhone.
///
/// iOS points are not a fixed physical size: an iPhone SE has about 163 points per inch,
/// most 3x iPhones about 153, and the mini models about 165. iOS has no public API for the
/// physical pixel density, so the app looks up the hardware model identifier and falls back
/// to a value based on the display scale for models it does not know.
enum PhysicalScale {
    /// Street width. An adult index fingertip contact patch is roughly 8-10 mm wide, so 9 mm
    /// is wide enough to follow by touch while leaving clear gaps between streets.
    static let streetWidthMillimeters: CGFloat = 9

    /// 460 ppi / 3 (iPhone 12 and later, non-mini).
    static let fallbackPointsPerInch3x: CGFloat = 460.0 / 3.0
    /// 326 ppi / 2 (iPhone SE 2nd/3rd gen, 8, XR, 11).
    static let fallbackPointsPerInch2x: CGFloat = 326.0 / 2.0

    /// Models whose points-per-inch differ from the fallback for their display scale.
    /// points per inch = pixels per inch / UIScreen.nativeScale.
    static let knownPointsPerInch: [String: CGFloat] = [
        // iPhone 12 mini, 13 mini: 476 ppi, nativeScale 2.88
        "iPhone13,1": 476.0 / 2.88,
        "iPhone14,4": 476.0 / 2.88,
        // iPhone 6s Plus, 7 Plus, 8 Plus: 401 ppi, nativeScale 2.608
        "iPhone8,2": 401.0 / 2.608,
        "iPhone9,2": 401.0 / 2.608,
        "iPhone9,4": 401.0 / 2.608,
        "iPhone10,2": 401.0 / 2.608,
        "iPhone10,5": 401.0 / 2.608,
        // iPhone X, XS, XS Max, 11 Pro, 11 Pro Max: 458 ppi @3x
        "iPhone10,3": 458.0 / 3.0,
        "iPhone10,6": 458.0 / 3.0,
        "iPhone11,2": 458.0 / 3.0,
        "iPhone11,4": 458.0 / 3.0,
        "iPhone11,6": 458.0 / 3.0,
        "iPhone12,3": 458.0 / 3.0,
        "iPhone12,5": 458.0 / 3.0,
    ]

    static func pointsPerInch(modelIdentifier: String, displayScale: CGFloat) -> CGFloat {
        if let known = knownPointsPerInch[modelIdentifier] {
            return known
        }
        return displayScale >= 3 ? fallbackPointsPerInch3x : fallbackPointsPerInch2x
    }

    static func points(millimeters: CGFloat, pointsPerInch: CGFloat) -> CGFloat {
        millimeters / 25.4 * pointsPerInch
    }

    /// The street width in points on this device.
    static func streetWidthPoints(
        displayScale: CGFloat,
        modelIdentifier: String = currentModelIdentifier()
    ) -> CGFloat {
        points(
            millimeters: streetWidthMillimeters,
            pointsPerInch: pointsPerInch(modelIdentifier: modelIdentifier, displayScale: displayScale)
        )
    }

    /// Hardware model identifier such as "iPhone15,2". In the Simulator this is the
    /// simulated device's identifier.
    static func currentModelIdentifier() -> String {
        if let simulated = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] {
            return simulated
        }
        var info = utsname()
        uname(&info)
        return withUnsafeBytes(of: info.machine) { raw in
            String(decoding: raw.prefix(while: { $0 != 0 }), as: UTF8.self)
        }
    }
}
