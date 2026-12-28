import SwiftUI

@MainActor
struct FleetView: View {
    @ObservedObject var garage: Garage
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    var body: some View {
        let data = garage.data
        let units = data.dash.units
        NavigationStack {
            List {
                Text(String(format: "FLEET   /   %.1f %@", units.convert(data.fleetMiles), units.rawValue))
                    .readout(14).foregroundColor(.cyan)
                ForEach(Category.allCases, id: \.self) { category in
                    let matches = VehicleCatalog.availableVehicles.filter {
                        $0.category == category && (query.isEmpty || $0.name.localizedCaseInsensitiveContains(query))
                    }
                    if !matches.isEmpty {
                        Section(category.rawValue) {
                            ForEach(matches) { car in
                                Button {
                                    garage.mutate { $0.select(car) }
                                    dismiss()
                                } label: {
                                    HStack {
                                        Sprite(build: Build(vehicleId: car.id)).frame(width: 82, height: 42)
                                        VStack(alignment: .leading, spacing: 5) {
                                            Text(car.name).font(.subheadline.bold())
                                            Text(String(format: "%d  ·  %.1f %@", car.year, units.convert(data.distance[car.id] ?? 0), units.rawValue))
                                                .readout().foregroundColor(.secondary)
                                        }
                                        Spacer()
                                        if car.id == data.dash.build.vehicleId {
                                            Image(systemName: "checkmark").foregroundColor(.cyan)
                                        }
                                    }.contentShape(Rectangle())
                                }.buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .searchable(text: $query)
            .navigationTitle("Fleet · \(VehicleCatalog.availableVehicles.count)")
            .toolbar { Button("Done") { dismiss() } }
        }
    }
}

struct Specs: View {
    @Environment(\.dismiss) private var dismiss
    @State private var left: Vehicle
    @State private var right: Vehicle
    let compare: Bool

    init(first: Vehicle, compare: Bool) {
        _left = State(initialValue: first)
        _right = State(initialValue: VehicleCatalog.availableVehicles.first { $0 != first } ?? first)
        self.compare = compare
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                HStack(alignment: .top, spacing: 8) {
                    column($left, against: compare ? right : nil)
                    if compare { column($right, against: left) }
                }
                Text("Reference figures vary by market, gearing and test conditions. Some speeds are electronically limited. Weights and acceleration are approximate.")
                    .font(.caption).foregroundColor(.secondary)
            }
            .padding(.horizontal, 10)
            .navigationTitle(compare ? "Head to head" : "Spec sheet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
    }

    private func column(_ choice: Binding<Vehicle>, against rival: Vehicle?) -> some View {
        let v = choice.wrappedValue
        return VStack(alignment: .leading, spacing: 12) {
            if compare {
                Menu {
                    Picker("Vehicle", selection: choice) {
                        ForEach(VehicleCatalog.availableVehicles) { car in Text(car.name).tag(car) }
                    }
                } label: {
                    HStack {
                        Text(v.shortName).lineLimit(1).minimumScaleFactor(0.55)
                        Image(systemName: "chevron.down")
                    }.font(.subheadline.bold()).frame(height: 32)
                }
            }
            Sprite(build: Build(vehicleId: v.id)).frame(maxWidth: .infinity).frame(height: 76)
            Text("\(String(v.year)) · \(v.country)").readout().foregroundColor(.secondary)
            Text(v.name).font(.headline).frame(height: compare ? 60 : nil, alignment: .top).minimumScaleFactor(0.65)
            ForEach(Metric.allCases, id: \.self) { metric in
                meter(metric, v, rival)
            }
            Divider()
            Text([v.engine, v.torque, v.drivetrain, v.transmission].joined(separator: "\n"))
                .font(.subheadline).fixedSize(horizontal: false, vertical: true)
            Text(v.funFact).font(.callout).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
        }.frame(maxWidth: .infinity, alignment: .leading).panel()
    }

    private func meter(_ metric: Metric, _ v: Vehicle, _ other: Vehicle?) -> some View {
        let value = metric.value(v)
        let win = other.map { metric.lowerWins ? value < metric.value($0) : value > metric.value($0) } ?? false
        let tint = win ? Color.green : Color.cyan
        return VStack(alignment: .leading, spacing: 4) {
            Text(metric.rawValue).readout(10).foregroundColor(.secondary)
            Text(String(format: metric.format, value)).readout(15).foregroundColor(tint)
            GeometryReader { proxy in
                Capsule().fill(tint).frame(width: proxy.size.width * CGFloat(min(1, value / metric.limit)))
            }.frame(height: 4).background(Color.white.opacity(0.12), in: Capsule())
        }
    }
}

private enum Metric: String, CaseIterable {
    case hp = "POWER", sprint = "0–60 MPH", speed = "TOP SPEED", weight = "WEIGHT", ratio = "LB / HP"
    var lowerWins: Bool { self != .hp && self != .speed }
    var format: String {
        switch self {
        case .hp: return "%.0f HP"
        case .sprint: return "%.1f S"
        case .speed: return "%.0f MPH"
        case .weight: return "%.0f LB"
        case .ratio: return "%.2f LB/HP"
        }
    }
    func value(_ v: Vehicle) -> Double {
        switch self {
        case .hp: return Double(v.horsepower)
        case .sprint: return v.zeroToSixty
        case .speed: return Double(v.topSpeedMph)
        case .weight: return Double(v.weightLbs)
        case .ratio: return v.poundsPerHP
        }
    }
    var limit: Double { VehicleCatalog.availableVehicles.map(value).max() ?? 1 }
}
