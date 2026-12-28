import SwiftUI

@MainActor
struct Customizer: View {
    @ObservedObject var garage: Garage
    private var build: Build { garage.data.dash.build }

    private func menu<T: Option>(_ label: String, _ path: WritableKeyPath<GarageData, T>) -> some View {
        HStack {
            Text(label)
            Spacer()
            Picker(label, selection: garage.binding(path)) {
                ForEach(Array(T.allCases), id: \.self) { option in
                    Text(option.rawValue.count <= 2 ? option.rawValue : option.rawValue.capitalized).tag(option)
                }
            }.labelsHidden()
        }
    }

    private func section<Content: View>(_ name: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(name).readout(12).foregroundColor(.cyan)
            content()
        }.font(.subheadline.weight(.medium)).panel()
    }

    var body: some View {
        section("01   /   FINISH") {
            HStack {
                Text("Body paint")
                Spacer()
                Text(build.paintId).foregroundColor(.secondary)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6)) {
                ForEach(Paint.palette, id: \.0) { item in
                    Button { garage.mutate { $0.dash.build.paintId = item.0 } } label: {
                        Circle().fill(item.1).frame(width: 31, height: 31)
                            .overlay {
                                if item.0 == "Factory" { Image(systemName: "arrow.uturn.backward").foregroundColor(.white) }
                            }
                            .padding(3)
                            .overlay(Circle().stroke(build.paintId == item.0 ? Color.cyan : .clear, lineWidth: 2))
                    }.accessibilityLabel(item.0)
                }
            }
            Divider()
            HStack {
                TextField("Vanity plate", text: Binding(get: { build.vanityPlate }, set: { text in
                    garage.mutate { $0.dash.build.vanityPlate = Build.sanitized(text) }
                }))
                .textInputAutocapitalization(.characters).autocorrectionDisabled()
                .keyboardType(.asciiCapable).textFieldStyle(.roundedBorder)
                Text("\(build.vanityPlate.count)/7").readout()
                Plate(build: build)
            }
            menu("Plate", \.dash.build.plateStyle)
        }
        section("02   /   SCENE & LIGHTS") {
            menu("Scenery", \.dash.scenery)
            Toggle("Headlights", isOn: garage.binding(\.dash.build.headlights))
            Toggle("Hazards", isOn: garage.binding(\.dash.build.hazards))
            Toggle("Underglow", isOn: garage.binding(\.dash.build.underglow))
            if build.underglow { menu("Neon", \.dash.build.underglowColor) }
        }
        section("03   /   INSTRUMENTS") {
            menu("Island HUD", \.dash.hud)
            menu("Distance", \.dash.units)
            Toggle("Live Fuel", isOn: garage.binding(\.dash.showFuelGauge))
            if garage.data.dash.showFuelGauge {
                Toggle("Auto Pit Stop", isOn: garage.binding(\.dash.autoPit))
            }
            Toggle("8h Refresh Reminder", isOn: garage.binding(\.reminder))
            Text("Cruise earns 0.6 mi/min, even away from the app. Pit stops pause mileage. Reopen to sync battery and mileage with the Island.")
                .font(.caption).foregroundColor(.secondary)
        }
        section("04   /   ROTATION") {
            menu("Auto-Shuffle", \.shuffle)
            if garage.data.shuffle != .off {
                Toggle("Rotate on launch", isOn: garage.binding(\.rotateAtLaunch))
            }
            Text(garage.data.shuffle == .off ? "Shuffle once from the full fleet." : "Rotates every five minutes while the app is open.").font(.caption).foregroundColor(.secondary)
        }
    }
}
