import Foundation

let catalog = VehicleCatalog.availableVehicles
precondition(catalog.count == 56)
precondition(Set(catalog.map(\.id)).count == catalog.count)
for vehicle in catalog {
    for suffix in ["", "_paint", "_detail"] {
        let name = vehicle.id + suffix
        let path = "SharedAssets/VehicleAssets.xcassets/\(name).imageset/\(name).png"
        precondition(FileManager.default.fileExists(atPath: path), "Missing " + name)
    }
}

let decoder = JSONDecoder()
let encoder = JSONEncoder()
let legacy = """
{
    "dash": {
        "build": {"vehicleId":"f40","paintId":"Solar","headlights":true,"underglow":false,
                  "underglowColor":"cyan","hazards":false,"vanityPlate":"FAST","plateStyle":"Classic White"},
        "mode":"cruise","hud":"fuel","scenery":"auto","batteryLevel":75,"isCharging":false,
        "showFuelGauge":true,"autoPit":true,"miles":10,"units":"MI","startedAt":0
    },
    "distance":{"f40":10},"slots":[null,null,null],"shuffle":"Off","rotateAtLaunch":false,"reminder":true
}
"""
var garage = try decoder.decode(GarageData.self, from: Data(legacy.utf8))
garage.restore()
precondition(garage.reminder && garage.dash.build.vanityPlate == "FAST")
let original = garage.dash.build
let start = Date(timeIntervalSinceReferenceDate: 120)
garage.anchor(start)
garage.settle(start.addingTimeInterval(300))
garage.settle(start.addingTimeInterval(300))
precondition(garage.distance["f40"] == 13)
garage.dash.isCharging = true
garage.anchor(start)
precondition(garage.cruiseAnchorDate == nil && garage.dash.drive == .park)
garage.settle(start.addingTimeInterval(600))
precondition(garage.fleetMiles == 13)
garage.dash.autoPit = false
precondition(garage.dash.drive == .cruise)
garage.step(1)
precondition(garage.dash.build.paintId == "Factory")
garage.dash.build.paintId = "#FD4371"
garage.dash.build.vanityPlate = Build.sanitized("cx$-90999")
precondition(garage.dash.build.vanityPlate == "CX-9099")
garage.remember()
let custom = garage.dash.build
garage.step(-1)
precondition(garage.dash.build == original)
garage.toggleFavorite("f40")
garage.slots[0] = custom
garage.shuffle = .dream
let bytes = try encoder.encode(garage)
var restored = try decoder.decode(GarageData.self, from: bytes)
restored.restore()
precondition(restored.favorite("f40") && restored.slots.count == 3)
restored.rotate()
precondition(restored.dash.build == custom)
restored.toggleFavorite("f40")
precondition(!restored.favorite("f40"))
restored.select(catalog[0])
restored.step(-1)
precondition(restored.dash.build.vehicle == catalog.last)
restored.step(1)
precondition(restored.dash.build.vehicle == catalog.first)
precondition(abs(UnitMode.km.convert(1) - 1.609344) < 0.000001)
print("PASS: 56 vehicles, 168 layers, v3 migration, mileage, pit stops, builds, favorites, plates, shuffle, wraparound, units")

let copy = try GarageData.backup(from: bytes)
var fresh = GarageData()
let session = fresh.dash.startedAt
fresh.load(copy)
precondition(fresh.dash.startedAt == session && !fresh.reminder && fresh.cruiseAnchorDate == nil)
precondition(fresh.fleetMiles == 13 && fresh.favorite("f40") && fresh.slots[0] == custom)
fresh.slots.removeAll()
let malformed = try encoder.encode(fresh)
precondition((try? GarageData.backup(from: malformed)) == nil)
precondition((try? GarageData.backup(from: Data("{}".utf8))) == nil)
print("PASS: backup import, session preservation and invalid backup rejection")
