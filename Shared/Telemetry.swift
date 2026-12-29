import SwiftUI

struct Plate: View {
    let build: Build
    private var ink: Color {
        switch build.plateStyle {
        case .cali: return .yellow
        case .stealth: return .gray
        case .jdm: return Color(red: 0, green: 0.34, blue: 0.17)
        default: return .black
        }
    }
    var body: some View {
        HStack(spacing: 2) {
            if build.plateStyle == .euro { Rectangle().fill(.blue).frame(width: 6, height: 15) }
            Text(build.vanityPlate.isEmpty ? "GARAGE" : build.vanityPlate)
                .tracking(build.plateStyle == .euro ? 1 : 0)
                .padding(.horizontal, 3)
        }
        .lineLimit(1).minimumScaleFactor(0.48)
        .font(.system(size: 11, weight: .black, design: .monospaced))
        .frame(minHeight: 15).padding(1)
        .foregroundColor(ink)
        .background([PlateStyle.stealth, .cali].contains(build.plateStyle) ? Color.black : .white)
        .overlay(RoundedRectangle(cornerRadius: 3).stroke(ink, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 3))
    }
}

struct Fuel: View {
    let dash: Dash
    var mini = false
    var body: some View {
        let tint = dash.low ? Color.orange : (dash.isCharging ? Color.green : Color.cyan)
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 2) {
                if dash.isCharging { Image(systemName: "bolt.fill") }
                if dash.low { Image(systemName: "fuelpump.fill") }
                if !mini { Text(dash.low ? "LOW FUEL" : dash.pit ? "PIT STOP" : "FUEL") }
                Text(dash.batteryLevel < 0 ? "—" : "\(dash.batteryLevel)%")
            }.font(.system(size: mini ? 10 : 11, weight: .bold, design: .monospaced))
            HStack(spacing: 1) {
                ForEach(0..<10, id: \.self) { index in
                    Rectangle().fill(index * 10 < dash.batteryLevel ? tint : Color.white.opacity(0.22))
                        .frame(width: mini ? 3 : 7, height: mini ? 3 : 5)
                }
            }
        }.foregroundColor(tint).lineLimit(1).minimumScaleFactor(0.6)
    }
}

struct HUD: View {
    let dash: Dash
    var compact = false
    var body: some View {
        Group {
            switch dash.hud {
            case .minimal: Color.clear.frame(width: 1, height: 1)
            case .fuel:
                if dash.showFuelGauge { Fuel(dash: dash, mini: true) }
                else { Text(dash.label) }
            case .mode: Text(dash.label)
            case .plate: Plate(build: dash.build)
            case .horsepower: Text("\(dash.build.vehicle.horsepower) HP")
            case .odometer: Text("\(Int(dash.units.convert(dash.miles))) \(dash.units.rawValue)")
            }
        }
        .font(.system(size: compact ? 10 : 13, weight: .heavy, design: .monospaced))
        .lineLimit(1).minimumScaleFactor(0.48).foregroundColor(.white)
    }
}
