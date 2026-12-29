import SwiftUI

@MainActor
struct Star: View {
    @ObservedObject var garage: Garage
    let car: Vehicle
    var body: some View {
        let saved = garage.data.favorite(car.id)
        Button { garage.star(car.id) } label: {
            Image(systemName: saved ? "star.fill" : "star")
                .foregroundColor(saved ? .yellow : .secondary)
                .frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .accessibilityLabel((saved ? "Remove from favorites, " : "Favorite, ") + car.name)
    }
}

private enum Sort: String, CaseIterable {
    case catalog = "Default", power = "Horsepower", speed = "Top speed", miles = "Most driven", year = "Newest", name = "Make"
}

@MainActor
struct FleetView: View {
    @ObservedObject var garage: Garage
    let selected: () -> Void
    @State private var query = ""
    @State private var favorites = false
    @State private var category: Category?
    @State private var sort = Sort.catalog

    private var matches: [Vehicle] {
        let words = query.split(whereSeparator: { $0.isWhitespace })
        let data = garage.data
        let cars = VehicleCatalog.availableVehicles.filter { car in
            let index = "\(car.name) \(car.year) \(car.category.rawValue) \(car.id) \(car.drivetrain) \(car.engine)"
            return (!favorites || data.favorite(car.id)) && (category == nil || car.category == category)
                && words.allSatisfy { index.localizedCaseInsensitiveContains(String($0)) }
        }
        return cars.sorted { a, b in
            switch sort {
            case .catalog: return false
            case .power: return a.horsepower > b.horsepower
            case .speed: return a.topSpeedMph > b.topSpeedMph
            case .miles: return data.distance[a.id, default: 0] > data.distance[b.id, default: 0]
            case .year: return a.year > b.year
            case .name: return a.name < b.name
            }
        }
    }

    var body: some View {
        let cars = matches
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("\(cars.count) VEHICLES").readout(12)
                        Spacer()
                        let unit = garage.data.dash.units
                        Text(String(format: "%.1f %@ TOTAL", unit.convert(garage.data.fleetMiles), unit.rawValue)).readout(12)
                    }.foregroundColor(.turbo)
                    filters
                    if cars.isEmpty {
                        VStack(spacing: 14) {
                            Image(systemName: favorites ? "star" : "magnifyingglass").font(.largeTitle)
                            Text(favorites ? "No favorites here yet" : "No vehicles found").font(.headline)
                            Text("Tap a star to keep a vehicle in your favorites.").font(.subheadline)
                            Button("Show all vehicles") { query = ""; favorites = false; category = nil }
                        }.multilineTextAlignment(.center).frame(maxWidth: .infinity).padding(.vertical, 40)
                    }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 138), spacing: 12)], spacing: 12) {
                        ForEach(cars) { car in tile(car) }
                    }
                }.padding(16)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.asphalt.ignoresSafeArea())
            .navigationTitle("Fleet")
            .toolbar {
                Menu {
                    Picker("Sort by", selection: $sort) {
                        ForEach(Sort.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                } label: { Label(sort == .catalog ? "Sort" : sort.rawValue, systemImage: "arrow.up.arrow.down") }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Model, year, engine or drivetrain")
        }
    }

    private var filters: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack {
                Button { favorites.toggle() } label: {
                    Image(systemName: favorites ? "star.fill" : "star").frame(minHeight: 25)
                }.tint(favorites ? .yellow : .white).accessibilityLabel("Favorites only")
                    .accessibilityAddTraits(favorites ? .isSelected : [])
                Button("All") { category = nil }.tint(category == nil ? .turbo : .white)
                ForEach(Category.allCases, id: \.self) { item in
                    Button(item.rawValue) { category = item }.tint(category == item ? .turbo : .white)
                }
            }.buttonStyle(.bordered).buttonBorderShape(.capsule).font(.subheadline.bold())
        }
    }

    private func tile(_ car: Vehicle) -> some View {
        let data = garage.data
        let active = data.dash.build.vehicleId == car.id
        let build = active ? data.dash.build : data.builds?[car.id] ?? Build(vehicleId: car.id)
        let unit = data.dash.units
        return Button {
            garage.mutate { $0.select(car) }
            selected()
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(car.make.uppercased()).readout(11).foregroundColor(active ? .turbo : .secondary)
                    .padding(.trailing, 30).frame(height: 23)
                Sprite(build: build).frame(maxWidth: .infinity).frame(height: 66)
                Text(car.shortName).font(.subheadline.bold()).lineLimit(1).minimumScaleFactor(0.6)
                Text("\(String(car.year))  ·  \(car.horsepower) HP").readout()
                Text(String(format: "%.1f %@", unit.convert(data.distance[car.id] ?? 0), unit.rawValue))
                    .readout().foregroundColor(.secondary)
            }.padding(12).frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.surface, in: RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(active ? Color.turbo : .clear, lineWidth: 1.5))
        }.buttonStyle(.plain).accessibilityAddTraits(active ? .isSelected : [])
            .overlay(alignment: .topTrailing) { Star(garage: garage, car: car) }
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
        let tint = win ? Color.green : Color.turbo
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
