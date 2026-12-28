import Foundation
import AppIntents
import WidgetKit

@available(iOS 17.0, *)
struct CarOption: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Vehicle"
    static var defaultQuery = CarQuery()
    let id: String
    var displayRepresentation: DisplayRepresentation {
        let car = VehicleCatalog.vehicle(id)
        return DisplayRepresentation(title: "\(car.name)", subtitle: "\(String(car.year))")
    }
}

@available(iOS 17.0, *)
struct CarQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [CarOption] {
        VehicleCatalog.availableVehicles.filter { identifiers.contains($0.id) }.map { CarOption(id: $0.id) }
    }
    func suggestedEntities() async throws -> [CarOption] {
        VehicleCatalog.availableVehicles.map { CarOption(id: $0.id) }
    }
    func defaultResult() async -> CarOption? { CarOption(id: VehicleCatalog.vehicle("elantra").id) }
}

@available(iOS 17.0, *)
struct PaintOptions: DynamicOptionsProvider {
    func results() async throws -> [String] { Paint.palette.map { $0.0 } }
}

@available(iOS 17.0, *)
struct SkyOptions: DynamicOptionsProvider {
    func results() async throws -> [String] { SceneryMode.allCases.map { $0.rawValue.capitalized } }
}

@available(iOS 17.0, *)
struct GlowOptions: DynamicOptionsProvider {
    func results() async throws -> [String] { Glow.allCases.map { $0.rawValue.capitalized } }
}

@available(iOS 17.0, *)
struct Setup: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Configure Island Garage"
    @Parameter(title: "Vehicle") var vehicle: CarOption?
    @Parameter(title: "Paint", optionsProvider: PaintOptions()) var paint: String?
    @Parameter(title: "Scenery", optionsProvider: SkyOptions()) var scenery: String?
    @Parameter(title: "Headlights", default: true) var headlights: Bool
    @Parameter(title: "Underglow", default: false) var underglow: Bool
    @Parameter(title: "Neon", optionsProvider: GlowOptions()) var neon: String?
    @Parameter(title: "Hazards", default: false) var hazards: Bool

    var entry: GarageEntry {
        var dash = Dash()
        dash.build.vehicleId = VehicleCatalog.vehicle(vehicle?.id ?? "elantra").id
        dash.build.paintId = paint ?? "Factory"
        dash.build.headlights = headlights
        dash.build.underglow = underglow
        dash.build.underglowColor = Glow(rawValue: (neon ?? "Cyan").lowercased()) ?? .cyan
        dash.build.hazards = hazards
        dash.scenery = SceneryMode(rawValue: (scenery ?? "Auto").lowercased()) ?? .auto
        return GarageEntry(dash: dash)
    }
}

@available(iOS 17.0, *)
struct ConfiguredProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> GarageEntry { GarageEntry() }
    func snapshot(for configuration: Setup, in context: Context) async -> GarageEntry { configuration.entry }
    func timeline(for configuration: Setup, in context: Context) async -> Timeline<GarageEntry> {
        configuration.entry.schedule()
    }
}
