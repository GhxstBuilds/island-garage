import SwiftUI

extension View {
    func panel() -> some View {
        padding(14)
            .background(Color(red: 0.075, green: 0.085, blue: 0.105), in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.09)))
    }
    func readout(_ size: CGFloat = 11) -> some View {
        font(.system(size: size, weight: .bold, design: .monospaced))
            .lineLimit(1).minimumScaleFactor(0.65)
    }
}

private enum Sheet: String, Identifiable {
    case fleet, specs, compare
    var id: String { rawValue }
}

@MainActor
struct ContentView: View {
    @ObservedObject var garage: Garage
    @State private var sheet: Sheet?
    @State private var saveIndex: Int?
    private var dash: Dash { garage.data.dash }
    private var car: Vehicle { dash.build.vehicle }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                stage
                dream
                activityButtons
                Customizer(garage: garage)
            }.padding(.horizontal, 16).padding(.bottom, 36)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .top, spacing: 0) {
            HStack {
                Image(systemName: "speedometer").foregroundColor(.cyan)
                Text("ISLAND GARAGE").font(.system(size: 19, weight: .black, design: .rounded)).italic()
                Spacer()
                Button { sheet = .fleet } label: {
                    Label("Fleet", systemImage: "square.grid.2x2.fill").readout(13)
                }.buttonStyle(.bordered)
            }.padding(.horizontal, 18).padding(.vertical, 9).background(.ultraThinMaterial)
        }
        .background(Color(white: 0.035).ignoresSafeArea())
        .sheet(item: $sheet) { item in
            switch item {
            case .fleet: FleetView(garage: garage)
            case .specs: Specs(first: car, compare: false)
            case .compare: Specs(first: car, compare: true)
            }
        }
        .alert("Island Garage", isPresented: Binding(get: { garage.message != nil },
            set: { if !$0 { garage.message = nil } })) {
            Button("OK") { garage.message = nil }
        } message: { Text(garage.message ?? "") }
        .confirmationDialog("Replace saved build?", isPresented: Binding(get: { saveIndex != nil },
            set: { if !$0 { saveIndex = nil } }), presenting: saveIndex) { i in
            Button("Update slot \(i + 1)") { save(i) }
            Button("Clear slot", role: .destructive) { garage.mutate { $0.slots[i] = nil } }
        }
    }

    private var stage: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button { sheet = .fleet } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(String(car.year))  /  \(car.make.uppercased())  /  \(car.country)").readout().foregroundColor(.cyan)
                        Text(car.shortName).font(.title2.bold()).lineLimit(1).minimumScaleFactor(0.65)
                    }
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down").foregroundColor(.secondary)
                }.contentShape(Rectangle())
            }.buttonStyle(.plain)
            TimelineView(.periodic(from: .now, by: dash.drive == .park && !dash.build.hazards ? 30 : 1.0 / 12)) { clock in
                ScenePanel(dash: dash, date: clock.date, frame: Int(clock.date.timeIntervalSinceReferenceDate * 12))
            }
            .aspectRatio(2.25, contentMode: .fit)
            HStack(spacing: 5) {
                Plate(build: dash.build)
                Spacer(minLength: 1)
                if dash.showFuelGauge { Fuel(dash: dash) }
                Spacer(minLength: 1)
                Odometer(dash: dash)
            }
            Picker("Drive", selection: garage.binding(\.dash.mode)) {
                ForEach(Drive.allCases, id: \.self) { mode in Text(mode.rawValue.uppercased()).tag(mode) }
            }.pickerStyle(.segmented)
            HStack {
                Button("Spec sheet") { sheet = .specs }
                Spacer()
                Text("\(car.horsepower) HP").foregroundColor(.secondary)
                Spacer()
                Button("Compare") { sheet = .compare }
            }.readout(12)
        }.panel()
    }

    private func save(_ i: Int) {
        garage.mutate { state in state.slots[i] = state.dash.build }
    }

    private var dream: some View {
        VStack(spacing: 6) {
            HStack {
                Text("DREAM GARAGE").foregroundColor(.secondary)
                Spacer()
                Button { garage.shuffle() } label: { Label("Shuffle", systemImage: "shuffle") }
            }.readout(12)
            HStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { i in
                    let slot = garage.data.slots[i]
                    VStack(spacing: 3) {
                        Button {
                            if let slot { garage.mutate { $0.dash.build = slot } }
                            else { save(i) }
                        } label: {
                            VStack(spacing: 2) {
                                if let slot {
                                    Sprite(build: slot).frame(height: 32)
                                    Text(slot.vehicle.shortName).readout(10)
                                } else {
                                    Image(systemName: "plus").frame(height: 32)
                                    Text("SAVE 0\(i + 1)").readout(10)
                                }
                            }.frame(maxWidth: .infinity).contentShape(Rectangle())
                        }.buttonStyle(.plain)
                        if slot != nil {
                            Button("Update") { saveIndex = i }.readout(10).padding(.vertical, 3)
                        }
                    }.padding(7).frame(maxWidth: .infinity, minHeight: 84)
                        .background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(slot == dash.build ? Color.cyan : .clear))
                }
            }
        }
    }

    private var activityButtons: some View {
        HStack {
            Button { garage.session(start: true) } label: {
                Label(garage.running ? "Refresh 8h" : "Start Live Activity", systemImage: "livephoto")
                    .frame(maxWidth: .infinity)
            }.buttonStyle(.borderedProminent).foregroundColor(.black)
            if garage.running {
                Button("Stop", role: .destructive) { garage.session(start: false) }.buttonStyle(.bordered)
            }
        }.disabled(garage.busy).controlSize(.large).font(.headline)
    }
}

private struct Odometer: View {
    let dash: Dash
    var body: some View {
        let tenths = Int((dash.units.convert(dash.miles) * 10).rounded())
        let digits = String(format: "%06d", tenths / 10)
        HStack(spacing: 1) {
            Text(String(digits.dropLast(3)) + "," + String(digits.suffix(3)))
                .tracking(1).padding(3).background(.black)
            Text(".\(tenths % 10)").padding(3).background(.white).foregroundColor(.black)
            Text(dash.units.rawValue).foregroundColor(.secondary)
        }.readout(11).clipShape(RoundedRectangle(cornerRadius: 3))
    }
}
