import SwiftUI

enum Paint {
    static let palette: [(String, Color)] = [
        ("Factory", .secondary), ("Alpine", .white), ("Graphite", Color(white: 0.19)),
        ("Rosso", Color(red: 1, green: 0.08, blue: 0.1)), ("Tangerine", .orange),
        ("Solar", .yellow), ("Acid", Color(red: 0.62, green: 1, blue: 0.1)),
        ("British Racing", Color(red: 0.03, green: 0.42, blue: 0.23)), ("Glacier", .cyan),
        ("Cobalt", Color(red: 0.09, green: 0.34, blue: 1)), ("Iris", .purple), ("Sakura", .pink)
    ]
    static func color(_ id: String) -> Color {
        if id.hasPrefix("#"), id.count == 7, let code = Int(id.dropFirst(), radix: 16) {
            return Color(red: Double(code >> 16) / 255, green: Double((code >> 8) & 255) / 255,
                         blue: Double(code & 255) / 255)
        }
        return palette.first { $0.0 == id }?.1 ?? .white
    }
}

extension Glow {
    var color: Color {
        switch self {
        case .cyan: return .cyan
        case .magenta: return Color(red: 1, green: 0, blue: 0.85)
        case .amber: return .orange
        case .lime: return Color(red: 0.6, green: 1, blue: 0)
        case .red: return .red
        case .ice: return Color(red: 0.85, green: 0.96, blue: 1)
        }
    }
}

struct Sprite: View {
    let build: Build
    func layer(_ suffix: String) -> some View {
        Image(build.vehicle.id + suffix).resizable().interpolation(.none).scaledToFit()
    }
    var body: some View {
        if build.paintId == build.vehicle.defaultPaintId {
            layer("")
        } else {
            ZStack {
                layer("_paint").colorMultiply(Paint.color(build.paintId))
                layer("_detail")
            }
        }
    }
}

struct Backdrop: View {
    let sky: SceneryMode
    var body: some View {
        Image("road_" + sky.resolved(Date()).rawValue)
            .resizable().interpolation(.none)
            .accessibilityHidden(true)
    }
}

struct Motor: View {
    let dash: Dash
    var live = false
    var frame = 0
    var compact = false

    var body: some View {
        GeometryReader { proxy in
            let unit = min(proxy.size.width / (compact ? 90 : 118), proxy.size.height / 44)
            let width = max(0, 88 * unit)
            let height = 40 * unit
            let lift = dash.drive == .cruise ? max(0.65, unit * 0.62) : max(0.35, unit * 0.3)
            ZStack {
                if dash.build.underglow {
                    Ellipse().fill(dash.build.underglowColor.color)
                        .frame(width: width * 0.76, height: 3 * unit)
                        .blur(radius: 2 * unit).offset(y: 17 * unit)
                }
                ZStack {
                    Sprite(build: dash.build)
                    Lamps(build: dash.build, blink: live || frame % 12 < 6, u: unit)
                }
                .offset(y: bounce * lift)
            }
            .frame(width: width, height: height)
            .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
            if compact && dash.drive == .cruise {
                road(proxy.size.width, max(10, unit * 15))
                    .position(x: proxy.size.width / 2, y: proxy.size.height / 2 + 20.7 * unit)
            }
        }
        .clipped().accessibilityElement(children: .ignore).accessibilityLabel(dash.build.vehicle.name)
    }

    private var bounce: CGFloat {
        guard !live, dash.drive != .park else { return 0 }
        let period = dash.drive == .idle ? 18 : 8
        return -0.5 + 0.5 * cos(CGFloat(frame % period) * 2 * .pi / CGFloat(period))
    }

    private func road(_ w: CGFloat, _ size: CGFloat) -> some View {
        HStack(spacing: 0) {
            ForEach(0..<5, id: \.self) { _ in
                Rectangle().frame(width: w * 0.12, height: max(1, size / 10))
                    .padding(.trailing, w * 0.13)
                    .offset(x: live ? 0 : -CGFloat(frame % 6) * w / 24 + w / 8)
            }
        }.foregroundColor(.yellow)
    }
}

private struct Lamps: View {
    let build: Build
    let blink: Bool
    let u: CGFloat

    private func marker(_ color: Color, x: CGFloat, y: CGFloat) -> some View {
        Rectangle().fill(color).frame(width: 3 * u, height: 1.6 * u)
            .shadow(color: color, radius: 2 * u).shadow(color: color, radius: 4 * u)
            .position(x: x * u, y: y * u)
    }
    var body: some View {
        let v = build.vehicle
        ZStack {
            if build.headlights {
                Path { p in
                    p.move(to: CGPoint(x: v.frontX * u, y: v.frontY * u))
                    p.addLine(to: CGPoint(x: 110 * u, y: (v.frontY - 4) * u))
                    p.addLine(to: CGPoint(x: 110 * u, y: 40 * u))
                    p.closeSubpath()
                }.fill(LinearGradient(colors: [.white.opacity(0.75), .clear], startPoint: .leading, endPoint: .trailing))
                marker(.white, x: v.frontX, y: v.frontY)
                marker(.red, x: v.rearX, y: v.rearY)
            }
            if build.hazards && blink {
                marker(.orange, x: v.frontX - 2, y: v.frontY + 2)
                marker(.orange, x: v.rearX + 2, y: v.rearY + 2)
            }
        }.frame(width: 88 * u, height: 40 * u)
    }
}

struct ScenePanel: View {
    let dash: Dash
    var date = Date()
    var live = false
    var frame = 0
    var body: some View {
        ZStack {
            Backdrop(sky: dash.pit ? .garage : dash.scenery.resolved(date))
            GeometryReader { proxy in
                let w = proxy.size.width
                let h = proxy.size.height
                let unit = min(w / 156, h / 70)
                let ground = h * 0.84
                Ellipse().fill(Color.black.opacity(0.6))
                    .frame(width: 85 * unit, height: 4 * unit)
                    .position(x: w / 2, y: ground)
                Motor(dash: dash, live: live, frame: frame)
                    .frame(width: w, height: 44 * unit)
                    .position(x: w / 2, y: ground - 16 * unit)
                if !dash.pit && dash.scenery != .garage {
                    let phase = live || dash.drive != .cruise ? 0 : CGFloat(frame % 16) / 16
                    Path { path in
                        for i in 0...4 {
                            path.addRect(CGRect(x: (CGFloat(i) - phase) * w / 4, y: h * 0.93,
                                                width: w / 8, height: max(1, h / 64)))
                        }
                    }.fill(Color.white.opacity(0.64))
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: live ? 9 : 16, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(dash.build.vehicle.name + ", " + dash.label)
    }
}
