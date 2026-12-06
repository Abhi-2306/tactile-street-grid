import SwiftUI

struct ContentView: View {
    @StateObject private var feedback = FeedbackCoordinator()
    @AppStorage("speechEnabled") private var speechEnabled = true
    @State private var showingSettings = false
    @Environment(\.displayScale) private var displayScale

    private let map = StreetMap.demo

    /// 9 mm in points on this iPhone. See PhysicalScale.
    private var streetWidth: CGFloat {
        PhysicalScale.streetWidthPoints(displayScale: displayScale)
    }

    var body: some View {
        VStack(spacing: 10) {
            // Visual echo of what was announced. Hidden from VoiceOver: the map's value
            // already carries it and speech announces it.
            Text(feedback.current.spokenText ?? "Drag a finger over the map")
                .font(.title3.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, minHeight: 44)
                .accessibilityHidden(true)

            StreetMapView(
                map: map,
                streetWidth: streetWidth,
                highlighted: feedback.current,
                onTouch: { point, size in
                    let result = map.hitTest(
                        point,
                        in: size,
                        streetWidth: streetWidth,
                        current: feedback.current,
                        hysteresis: 4
                    )
                    feedback.fingerMoved(to: result)
                },
                onLift: { feedback.fingerLifted() }
            )

            Button {
                showingSettings = true
            } label: {
                Label("Settings", systemImage: "gearshape")
                    .font(.title3.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 56)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityHint("Turn spoken street names on or off.")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .sheet(isPresented: $showingSettings) {
            SettingsView(speechEnabled: $speechEnabled, streetWidthPoints: streetWidth)
        }
        .onAppear {
            feedback.speechEnabled = speechEnabled
            if ProcessInfo.processInfo.arguments.contains("-screenshotDemo"),
               let oak = map.street(named: "Oak Street"),
               let second = map.street(named: "2nd Avenue") {
                feedback.showWithoutFeedback(.intersection(horizontal: oak, vertical: second))
            }
        }
        .onChange(of: speechEnabled) { _, newValue in
            feedback.speechEnabled = newValue
        }
    }
}

#Preview {
    ContentView()
}
