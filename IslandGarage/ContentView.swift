import SwiftUI

extension Color {
    static let turbo = Color(red: 0.35, green: 1, blue: 0.79)
    static let asphalt = Color(red: 0.035, green: 0.045, blue: 0.085)
    static let surface = Color(red: 0.085, green: 0.099, blue: 0.15)
}

extension View {
    func panel() -> some View {
        padding(15)
            .background(Color.surface, in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(.white.opacity(0.07)))
    }
    func readout(_ size: CGFloat = 11) -> some View {
        font(.system(size: size, weight: .bold, design: .monospaced))
            .lineLimit(1).minimumScaleFactor(0.65)
    }
}

private enum Screen: String { case garage, fleet, studio, settings }
private enum Detail: String, Identifiable {
    case specs, compare, poster
    var id: String { rawValue }
}

@MainActor
struct ContentView: View {
    @ObservedObject var garage: Garage
    @State private var screen = Screen.garage
    @State private var detail: Detail?
    @State private var saveIndex: Int?
    private var dash: Dash { garage.data.dash }
    private var car: Vehicle { dash.build.vehicle }

    var body: some View {
        TabView(selection: $screen) {
            home.tabItem { Label("Garage", systemImage: "car.fill") }.tag(Screen.garage)
            FleetView(garage: garage) { screen = .garage }
                .tabItem { Label("Fleet", systemImage: "square.grid.2x2.fill") }.tag(Screen.fleet)
            Customizer(garage: garage)
                .tabItem { Label("Studio", systemImage: "paintpalette.fill") }.tag(Screen.studio)
            Preferences(garage: garage)
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }.tag(Screen.settings)
        }
        #if DEBUG
        .task {
            // Let CI capture each tab from a single cold launch. Never compiled into the IPA.
            guard ProcessInfo.processInfo.arguments.contains("--capture-tabs") else { return }
            let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            for tab in [Screen.garage, .fleet, .studio, .settings] {
                screen = tab
                try? await Task.sleep(nanoseconds: 3_000_000_000)
                let marker = folder.appendingPathComponent(tab.rawValue)
                try? Data().write(to: marker)
                while FileManager.default.fileExists(atPath: marker.path) && !Task.isCancelled {
                    try? await Task.sleep(nanoseconds: 300_000_000)
                }
                if Task.isCancelled { return }
            }
        }
        #endif
        .sheet(item: $detail) { item in
            switch item {
            case .specs: Specs(first: car, compare: false)
            case .compare: Specs(first: car, compare: true)
            case .poster: PosterSheet(dash: dash)
            }
        }
        .alert("Island Garage", isPresented: Binding(get: { garage.message != nil },
            set: { if !$0 { garage.message = nil } })) {
            Button("OK") { garage.message = nil }
        } message: { Text(garage.message ?? "") }
        .confirmationDialog("Saved build", isPresented: Binding(get: { saveIndex != nil },
            set: { if !$0 { saveIndex = nil } }), presenting: saveIndex) { i in
            Button("Replace with current build") { save(i) }
            Button("Clear slot", role: .destructive) { garage.mutate { $0.slots[i] = nil } }
        }
    }

    private var home: some View {
        ScrollView {
            VStack(spacing: 18) {
                HStack {
                    Wordmark()
                    Spacer()
                    Button { detail = .poster } label: {
                        Image(systemName: "square.and.arrow.up").frame(width: 44, height: 44)
                    }.accessibilityLabel("Share build")
                    Button { screen = .fleet } label: {
                        Label("Fleet", systemImage: "square.grid.2x2.fill")
                            .font(.subheadline.bold()).padding(.horizontal, 13).frame(height: 38)
                            .background(Color.surface, in: Capsule())
                    }.frame(minHeight: 44)
                }
                stage
                controls
                dream
                HStack(spacing: 12) {
                    Button { detail = .specs } label: {
                        Label("Specs", systemImage: "speedometer").frame(maxWidth: .infinity)
                    }
                    Button { detail = .compare } label: {
                        Label("Compare", systemImage: "arrow.left.arrow.right").frame(maxWidth: .infinity)
                    }
                }.buttonStyle(.bordered).controlSize(.large).font(.subheadline.bold())
            }.padding(.horizontal, 18).padding(.top, 6).padding(.bottom, 26)
        }.background(Color.asphalt.ignoresSafeArea())
    }

    private var stage: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(String(car.year))   /   \(car.make.uppercased())   /   \(car.horsepower) HP")
                        .readout(12).foregroundColor(.turbo)
                    Text(car.shortName).font(.system(size: 32, weight: .heavy, design: .rounded))
                        .lineLimit(1).minimumScaleFactor(0.57)
                }
                Spacer(minLength: 4)
                Star(garage: garage, car: car)
            }
            ZStack {
                RoadPreview(dash: dash)
                    .gesture(DragGesture(minimumDistance: 22).onEnded { drag in
                        let x = drag.translation.width
                        if abs(x) > max(32, abs(drag.translation.height)) { step(x < 0 ? 1 : -1) }
                    })
                HStack {
                    arrow(-1)
                    Spacer()
                    arrow(1)
                }.padding(.horizontal, 2)
            }
            HStack {
                Plate(build: dash.build)
                Spacer(minLength: 2)
                if dash.showFuelGauge { Fuel(dash: dash) }
                Spacer(minLength: 2)
                Text(String(format: "%.1f %@", dash.units.convert(dash.miles), dash.units.rawValue))
                    .readout(14).monospacedDigit()
            }.padding(.horizontal, 5)
        }
    }

    private func step(_ direction: Int) {
        garage.mutate { $0.step(direction) }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    private func arrow(_ direction: Int) -> some View {
        Button { step(direction) } label: {
            Image(systemName: direction < 0 ? "chevron.left" : "chevron.right")
                .font(.headline).frame(width: 31, height: 31)
                .background(.black.opacity(0.55), in: Circle())
                .frame(width: 44, height: 52).contentShape(Rectangle())
        }.foregroundColor(.white).accessibilityLabel(direction < 0 ? "Previous vehicle" : "Next vehicle")
    }

    private var controls: some View {
        VStack(spacing: 12) {
            HStack(spacing: 4) {
                ForEach([Drive.park, .idle, .cruise], id: \.self) { mode in
                    let selected = dash.mode == mode
                    Button {
                        garage.mutate { $0.dash.mode = mode }
                    } label: {
                        Label(mode.rawValue.capitalized, systemImage: mode.symbol)
                            .font(.subheadline.bold()).lineLimit(1).minimumScaleFactor(0.7)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .foregroundColor(selected ? .turbo : .secondary)
                            .background(selected ? Color.turbo.opacity(0.13) : .clear, in: RoundedRectangle(cornerRadius: 11))
                    }.accessibilityAddTraits(selected ? .isSelected : [])
                }
            }.padding(4).background(Color.surface, in: RoundedRectangle(cornerRadius: 15))
            if dash.pit {
                Text("Charging · \(dash.mode.rawValue.capitalized) resumes when you unplug.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            HStack {
                Button { garage.session(start: true) } label: {
                    Label(garage.running ? "Refresh Live Activity" : "Start Live Activity",
                          systemImage: garage.running ? "arrow.clockwise" : "livephoto")
                        .font(.headline).frame(maxWidth: .infinity, minHeight: 32)
                }.buttonStyle(.borderedProminent).foregroundColor(.asphalt)
                if garage.running {
                    Button("Stop", role: .destructive) { garage.session(start: false) }.buttonStyle(.bordered)
                }
            }.disabled(garage.busy).controlSize(.large)
            if garage.running {
                HStack {
                    Circle().fill(Color.turbo).frame(width: 7, height: 7)
                    Text("LIVE   /   TIME LEFT")
                    Spacer()
                    Text(timerInterval: dash.startedAt...dash.startedAt.addingTimeInterval(28800))
                        .multilineTextAlignment(.trailing)
                }.readout(12).foregroundColor(.turbo)
            }
        }
    }

    private func save(_ i: Int) {
        garage.mutate(push: false) { state in state.slots[i] = state.dash.build }
    }

    private var dream: some View {
        VStack(spacing: 4) {
            HStack {
                Text("Dream Garage").font(.title3.bold())
                Spacer()
                Button { garage.shuffle() } label: {
                    Label("Shuffle", systemImage: "shuffle").font(.subheadline.bold()).frame(height: 44)
                }
            }
            HStack(spacing: 9) {
                ForEach(0..<3, id: \.self) { i in
                    let slot = garage.data.slots[i]
                    VStack(spacing: 0) {
                        Button {
                            if let slot { garage.mutate { $0.dash.build = slot } }
                            else { save(i) }
                        } label: {
                            VStack(spacing: 4) {
                                if let slot {
                                    Sprite(build: slot).frame(height: 38)
                                    Text(slot.vehicle.shortName).readout(11)
                                } else {
                                    Image(systemName: "plus").font(.title3).foregroundColor(.turbo)
                                    Text("SAVE 0\(i + 1)").readout(11).foregroundStyle(.secondary)
                                }
                            }.frame(maxWidth: .infinity, minHeight: 68).contentShape(Rectangle())
                        }.buttonStyle(.plain)
                        if slot != nil {
                            Button("Edit") { saveIndex = i }.font(.footnote.bold()).frame(minHeight: 36)
                        }
                    }.padding(5).frame(maxWidth: .infinity, minHeight: 104)
                        .background(Color.surface, in: RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(slot == dash.build ? Color.turbo : .white.opacity(0.1)))
                }
            }
        }
    }
}

extension Drive {
    var symbol: String {
        switch self {
        case .park: return "parkingsign.circle.fill"
        case .idle: return "waveform"
        case .cruise: return "speedometer"
        }
    }
}

struct RoadPreview: View {
    let dash: Dash
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        let moving = !reduceMotion && (dash.drive != .park || dash.build.hazards)
        TimelineView(.periodic(from: .now, by: moving ? 1.0 / 12 : 60)) { clock in
            ScenePanel(dash: dash, date: clock.date,
                       frame: moving ? Int(clock.date.timeIntervalSinceReferenceDate * 12) : 0)
        }.aspectRatio(240.0 / 112, contentMode: .fit)
    }
}

struct Wordmark: View {
    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: 3) {
                ForEach(0..<3, id: \.self) { i in
                    Rectangle().fill(Color.turbo.opacity(0.4 + Double(i) * 0.3)).frame(width: 5, height: 17)
                }
            }.transformEffect(CGAffineTransform(a: 1, b: 0, c: -0.32, d: 1, tx: 4, ty: 0))
            Text("ISLAND GARAGE").italic().font(.system(size: 18, weight: .black, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.7)
        }
    }
}
