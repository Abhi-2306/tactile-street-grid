import SwiftUI

/// Draws the street grid and reports raw touch locations. It holds no feedback logic.
struct StreetMapView: View {
    let map: StreetMap
    let streetWidth: CGFloat
    let highlighted: HitResult
    let onTouch: (CGPoint, CGSize) -> Void
    let onLift: () -> Void

    private struct Crossing: Identifiable {
        let horizontal: Street
        let vertical: Street
        var id: String { horizontal.name + "|" + vertical.name }
    }

    private var crossings: [Crossing] {
        map.horizontalStreets.flatMap { horizontal in
            map.verticalStreets.map { Crossing(horizontal: horizontal, vertical: $0) }
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            ZStack(alignment: .topLeading) {
                Rectangle()
                    .fill(Color(red: 0.88, green: 0.93, blue: 0.86))

                ForEach(map.streets) { street in
                    streetShape(street, size: size)
                }

                ForEach(crossings) { crossing in
                    crossingShape(crossing, size: size)
                }

                ForEach(map.streets) { street in
                    label(street, size: size)
                }
            }
            .frame(width: size.width, height: size.height)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .local)
                    .onChanged { value in onTouch(value.location, size) }
                    .onEnded { _ in onLift() }
            )
        }
        // One accessibility element whose touches go straight to the app while VoiceOver is
        // on (direct interaction), so the map can be explored by dragging, just as without VoiceOver.
        .accessibilityElement()
        .accessibilityLabel("Street map")
        .accessibilityValue(highlighted.spokenText ?? "")
        .accessibilityHint("Drag one finger to explore. Streets and intersections are announced as you touch them.")
        .accessibilityAddTraits(.allowsDirectInteraction)
    }

    private func isHighlighted(_ street: Street) -> Bool {
        highlighted.streets.contains(street)
    }

    private func streetShape(_ street: Street, size: CGSize) -> some View {
        let rect = map.rect(for: street, in: size, streetWidth: streetWidth)
        return Rectangle()
            .fill(isHighlighted(street) ? Color.yellow : Color(white: 0.28))
            .frame(width: rect.width, height: rect.height)
            .position(x: rect.midX, y: rect.midY)
    }

    private func crossingShape(_ crossing: Crossing, size: CGSize) -> some View {
        let x = map.centerLine(of: crossing.vertical, in: size)
        let y = map.centerLine(of: crossing.horizontal, in: size)
        let active = highlighted == .intersection(horizontal: crossing.horizontal, vertical: crossing.vertical)
        return Rectangle()
            .fill(active ? Color.orange : Color(white: 0.12))
            .frame(width: streetWidth, height: streetWidth)
            .position(x: x, y: y)
    }

    /// Centre and width of the gap between the first two streets of the other direction,
    /// where a street's name label fits without overlapping an intersection.
    private func labelSlot(_ crossStreets: [Street], extent: CGFloat) -> (mid: CGFloat, width: CGFloat) {
        guard crossStreets.count >= 2 else {
            return (extent / 2, extent / 2)
        }
        let first = crossStreets[0].position * extent
        let second = crossStreets[1].position * extent
        return ((first + second) / 2, max(second - first - streetWidth - 8, 20))
    }

    @ViewBuilder
    private func label(_ street: Street, size: CGSize) -> some View {
        let rect = map.rect(for: street, in: size, streetWidth: streetWidth)
        let text = Text(street.name)
            .font(.caption.weight(.bold))
            .foregroundStyle(isHighlighted(street) ? Color.black : Color.white)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
        switch street.axis {
        case .horizontal:
            let slot = labelSlot(map.verticalStreets, extent: size.width)
            text
                .frame(width: slot.width)
                .position(x: slot.mid, y: rect.midY)
        case .vertical:
            let slot = labelSlot(map.horizontalStreets, extent: size.height)
            text
                .frame(width: slot.width)
                .rotationEffect(.degrees(-90))
                .position(x: rect.midX, y: slot.mid)
        }
    }
}
