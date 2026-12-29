import SwiftUI

@MainActor
private struct OptionRow<T: Option>: View {
    let label: String
    @Binding var selection: T
    init(_ label: String, _ selection: Binding<T>) {
        self.label = label
        _selection = selection
    }
    var body: some View {
        Picker(label, selection: $selection) {
            ForEach(Array(T.allCases), id: \.self) { option in
                Text(option.rawValue == option.rawValue.lowercased() ? option.rawValue.capitalized : option.rawValue)
                    .tag(option)
            }
        }
    }
}

@MainActor
struct Customizer: View {
    @ObservedObject var garage: Garage
    private var dash: Dash { garage.data.dash }
    private var build: Build { dash.build }
    @FocusState private var typing: Bool
    private var color: Binding<Color> {
        Binding(get: { Paint.color(build.paintId) }, set: { newColor in
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            guard UIColor(newColor).getRed(&r, green: &g, blue: &b, alpha: &a) else { return }
            let rgb = [r,g,b].map { Int((min(1, max(0, $0)) * 255).rounded()) }
            let id = String(format: "#%02X%02X%02X", rgb[0], rgb[1], rgb[2])
            garage.mutate { $0.dash.build.paintId = id }
        })
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if !typing {
                    RoadPreview(dash: dash).padding(.horizontal, 16).padding(.vertical, 8)
                }
                Form {
                    Section {
                        paints
                        ColorPicker("Custom color", selection: color, supportsOpacity: false)
                    } header: {
                        HStack {
                            Text("Paint")
                            Spacer()
                            Text(build.paintId).foregroundColor(.turbo)
                        }
                    } footer: {
                        Text("Changes save automatically for this vehicle.")
                    }
                    Section("Scenery") {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(SceneryMode.allCases, id: \.self) { sky in
                                    Button { garage.mutate { $0.dash.scenery = sky } } label: {
                                        VStack {
                                            Backdrop(sky: sky).frame(width: 88, height: 48)
                                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                                .overlay(RoundedRectangle(cornerRadius: 8)
                                                    .strokeBorder(dash.scenery == sky ? Color.turbo : .clear, lineWidth: 2))
                                            Text(sky.rawValue.capitalized).font(.caption.bold())
                                        }
                                    }.buttonStyle(.plain).accessibilityAddTraits(dash.scenery == sky ? .isSelected : [])
                                }
                            }
                        }
                        if dash.pit {
                            Text("Auto Pit Stop shows the workshop while charging.").font(.footnote)
                        }
                    }
                    Section("Lighting") {
                        Toggle("Headlights", isOn: garage.binding(\.dash.build.headlights))
                        Toggle("Hazards", isOn: garage.binding(\.dash.build.hazards))
                        Toggle("Underglow", isOn: garage.binding(\.dash.build.underglow))
                        if build.underglow { OptionRow("Neon", garage.binding(\.dash.build.underglowColor)) }
                    }
                    Section("License plate") {
                        HStack {
                            TextField("Vanity plate", text: Binding(get: { build.vanityPlate }, set: { text in
                                garage.mutate { $0.dash.build.vanityPlate = Build.sanitized(text) }
                            }))
                            .focused($typing).textInputAutocapitalization(.characters).autocorrectionDisabled()
                            .keyboardType(.asciiCapable).submitLabel(.done)
                            Text("\(build.vanityPlate.count)/7").readout()
                            Plate(build: build)
                        }
                        OptionRow("Style", garage.binding(\.dash.build.plateStyle))
                    }
                }.scrollContentBackground(.hidden).scrollDismissesKeyboard(.interactively)
            }
            .background(Color.asphalt.ignoresSafeArea())
            .navigationTitle("Studio · " + build.vehicle.shortName)
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var paints: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 6) {
            ForEach(Paint.palette, id: \.0) { item in
                Button { garage.mutate { $0.dash.build.paintId = item.0 } } label: {
                    Circle().fill(item.1).frame(width: 30, height: 30)
                        .overlay {
                            if item.0 == "Factory" { Image(systemName: "arrow.uturn.backward").foregroundColor(.white) }
                        }
                        .padding(3)
                        .overlay(Circle().stroke(build.paintId == item.0 ? Color.turbo : .clear, lineWidth: 2))
                        .frame(height: 44)
                }.buttonStyle(.plain).accessibilityLabel(item.0)
                    .accessibilityAddTraits(build.paintId == item.0 ? .isSelected : [])
            }
        }
    }
}

@MainActor
struct Preferences: View {
    @ObservedObject var garage: Garage
    @Environment(\.openURL) private var openURL
    var body: some View {
        let dash = garage.data.dash
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        HStack {
                            Motor(dash: dash, live: true, compact: true).frame(width: 46, height: 23)
                            Spacer()
                            HUD(dash: dash, compact: true).frame(maxWidth: 48)
                        }.padding(.horizontal, 12).frame(width: 220, height: 40).background(.black, in: Capsule())
                        Spacer()
                    }.accessibilityLabel("Compact Island preview")
                    OptionRow("Island display", garage.binding(\.dash.hud))
                    Toggle("Refresh reminder", isOn: garage.binding(\.reminder))
                    Button("Open iPhone settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                } header: { Text("Live Activity") } footer: {
                    Text("Start from Garage to show your car on the Lock Screen and supported Dynamic Islands. iOS ends activities after up to 8 hours. Reminders arrive 15 minutes before then.")
                }
                Section {
                    OptionRow("Distance", garage.binding(\.dash.units))
                    Toggle("Battery fuel gauge", isOn: garage.binding(\.dash.showFuelGauge))
                    if dash.showFuelGauge { Toggle("Auto Pit Stop", isOn: garage.binding(\.dash.autoPit)) }
                } header: { Text("Instruments") } footer: {
                    Text("Cruise earns 0.6 simulated miles per minute, even away from the app. Auto Pit Stop pauses travel while charging. Reopen the app to sync battery and distance.")
                }
                Section {
                    OptionRow("Auto-shuffle", garage.binding(\.shuffle))
                    if garage.data.shuffle != .off {
                        Toggle("Rotate on launch", isOn: garage.binding(\.rotateAtLaunch))
                    }
                } header: { Text("Rotation") } footer: {
                    Text(garage.data.shuffle == .off ? "Shuffle in Garage picks from the full fleet." : "Rotates every five minutes while the app is open.")
                }
                BackupControls(garage: garage)
                Section("Widgets") {
                    Text("Add Island Garage from your Home Screen widget gallery. On iOS 17 or later, hold the widget and choose Edit Widget to customize its car separately.")
                        .font(.subheadline)
                }
            }.scrollContentBackground(.hidden).background(Color.asphalt.ignoresSafeArea())
                .navigationTitle("Settings")
        }
    }
}
