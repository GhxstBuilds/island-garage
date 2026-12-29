import Foundation
#if os(iOS)
import ActivityKit
#endif

protocol Option: RawRepresentable, CaseIterable, Hashable, Codable where RawValue == String {}
enum Drive: String, Option { case cruise, idle, park }
enum IslandHUDMode: String, Option { case fuel, odometer, horsepower, plate, mode, minimal }
enum Glow: String, Option { case cyan, magenta, amber, lime, red, ice = "ice white" }
enum PlateStyle: String, Option {
    case classic = "Classic White", cali = "Cali Black & Gold", jdm = "JDM Green"
    case euro = "Euro Wide", stealth = "Midnight Stealth"
}
enum UnitMode: String, Option {
    case mi = "MI", km = "KM"
    func convert(_ miles: Double) -> Double { miles * (self == .km ? 1.609344 : 1) }
}
enum SceneryMode: String, Option {
    case auto, dawn, day, sunset, midnight, garage
    func resolved(_ date: Date) -> Self {
        guard self == .auto else { return self }
        switch Calendar.current.component(.hour, from: date) {
        case 5..<7: return .dawn
        case 7..<17: return .day
        case 17..<20: return .sunset
        default: return .midnight
        }
    }
}

struct Build: Codable, Hashable {
    var vehicleId = "elantra"
    var paintId = "Factory"
    var headlights = true
    var underglow = false
    var underglowColor = Glow.cyan
    var hazards = false
    var vanityPlate = "NLINE25"
    var plateStyle = PlateStyle.classic
    var vehicle: Vehicle { VehicleCatalog.vehicle(vehicleId) }

    static func sanitized(_ text: String) -> String {
        String(text.uppercased().filter { "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789- ".contains($0) }.prefix(7))
    }
}

struct GarageAttributes {
    struct ContentState: Codable, Hashable {
        var build = Build()
        var mode = Drive.park
        var hud = IslandHUDMode.fuel
        var scenery = SceneryMode.sunset
        var batteryLevel = -1
        var isCharging = false
        var showFuelGauge = true
        var autoPit = true
        var miles = 0.0
        var units = UnitMode.mi
        var startedAt = Date()
        var pit: Bool { showFuelGauge && autoPit && isCharging }
        var low: Bool { showFuelGauge && !isCharging && (0...20).contains(batteryLevel) }
        var drive: Drive { pit ? .park : mode }
        var label: String { pit ? "PIT" : mode.rawValue.uppercased() }
    }
}
typealias Dash = GarageAttributes.ContentState

#if os(iOS)
extension GarageAttributes: ActivityAttributes {}
#endif
