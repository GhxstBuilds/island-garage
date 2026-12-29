import Foundation

enum Shuffle: String, Option {
    case off = "Off", dream = "Dream Garage", fleet = "Full Fleet"
}

struct GarageData: Codable {
    var dash = Dash()
    var distance: [String: Double] = [:]
    var cruiseAnchorDate: Date?
    var slots: [Build?] = [nil, nil, nil]
    var shuffle = Shuffle.off
    var rotateAtLaunch = false
    var reminder = false
    // Optional fields allow previously saved v3 garages to decode unchanged.
    var favorites: Set<String>?
    var builds: [String: Build]?
    var fleetMiles: Double { distance.values.reduce(0, +) }

    mutating func settle(_ now: Date) {
        if let anchor = cruiseAnchorDate {
            distance[dash.build.vehicleId, default: 0] += max(0, now.timeIntervalSince(anchor)) / 100
        }
        cruiseAnchorDate = nil
    }
    mutating func anchor(_ now: Date) {
        dash.miles = distance[dash.build.vehicleId, default: 0]
        cruiseAnchorDate = dash.drive == .cruise ? now : nil
    }
    mutating func select(_ car: Vehicle) {
        guard car.id != dash.build.vehicleId else { return }
        if let saved = builds?[car.id] {
            dash.build = saved
        } else {
            dash.build.vehicleId = car.id
            dash.build.paintId = car.defaultPaintId
        }
    }

    mutating func remember() {
        if builds == nil { builds = [:] }
        builds?[dash.build.vehicleId] = dash.build
    }

    func favorite(_ id: String) -> Bool { favorites?.contains(id) == true }

    mutating func toggleFavorite(_ id: String) {
        var ids = favorites ?? []
        if !ids.insert(id).inserted { ids.remove(id) }
        favorites = ids
    }

    mutating func step(_ direction: Int) {
        let cars = VehicleCatalog.availableVehicles
        let index = cars.firstIndex(of: dash.build.vehicle) ?? 0
        select(cars[(index + direction + cars.count) % cars.count])
    }

    mutating func restore() {
        dash.build.vehicleId = dash.build.vehicle.id
        slots = (Array(slots.prefix(3)) + Array(repeating: nil, count: max(0, 3 - slots.count))).map { slot in
            guard let slot, slot.vehicle.id == slot.vehicleId else { return nil }
            return slot
        }
        remember()
        if rotateAtLaunch && shuffle != .off { rotate() }
    }
    mutating func rotate() {
        if shuffle == .dream {
            let builds = slots.compactMap { $0 }
            if let next = builds.filter({ $0 != dash.build }).randomElement() ?? builds.first {
                dash.build = next
            }
        } else if let next = VehicleCatalog.availableVehicles.filter({ $0.id != dash.build.vehicleId }).randomElement() {
            select(next)
        }
    }
}
