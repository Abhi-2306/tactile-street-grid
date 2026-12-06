import SwiftUI

struct SettingsView: View {
    @Binding var speechEnabled: Bool
    let streetWidthPoints: CGFloat
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Speak street names", isOn: $speechEnabled)
                        .frame(minHeight: 52)
                } footer: {
                    Text("Haptics stay on when speech is off.")
                }

                Section("Map") {
                    LabeledContent(
                        "Street width",
                        value: String(
                            format: "%.0f mm (%.0f points on this iPhone)",
                            Double(PhysicalScale.streetWidthMillimeters),
                            Double(streetWidthPoints)
                        )
                    )
                    .frame(minHeight: 44)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .frame(minWidth: 44, minHeight: 44)
                }
            }
        }
    }
}
