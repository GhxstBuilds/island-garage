import SwiftUI

enum Paint {
    static let palette: [(String, Color)] = [
        ("Factory", .secondary), ("Alpine", .white), ("Graphite", Color(white: 0.19)),
        ("Rosso", Color(red: 1, green: 0.08, blue: 0.1)), ("Tangerine", .orange),
        ("Solar", .yellow), ("Acid", Color(red: 0.62, green: 1, blue: 0.1)),
        ("British Racing", Color(red: 0.03, green: 0.42, blue: 0.23)), ("Glacier", .cyan),
        ("Cobalt", Color(red: 0.09, green: 0.34, blue: 1)), ("Iris", .purple), ("Sakura", .pink)
    ]
    static func color(_ id: String) -> Color { palette.first { $0.0 == id }?.1 ?? .white }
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
    private var colors: [Color] {
        switch sky {
        case .dawn: return [.indigo, .pink, .orange]
        case .day: return [.blue, .cyan, .white]
        case .sunset: return [.purple, .red, .orange]
        case .garage: return [.black, .gray]
        default: return [.black, .indigo]
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let h = proxy.size.height
            ZStack(alignment: .topLeading) {
                LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
                    .opacity(0.64).frame(height: h * 0.76)
                if sky == .garage {
                    Path { p in
                        for i in 1...17 {
                            let x = CGFloat(i) * w / 18
                            p.move(to: CGPoint(x: x, y: 0))
                            p.addLine(to: CGPoint(x: x, y: h))
                        }
                        for i in 1...6 {
                            let y = CGFloat(i) * h / 7
                            p.move(to: CGPoint(x: 0, y: y))
                            p.addLine(to: CGPoint(x: w, y: y))
                        }
                    }.stroke(Color.white.opacity(0.1), lineWidth: 1)
                    Rectangle().fill(.cyan.opacity(0.6)).frame(width: w * 0.6, height: 2)
                        .offset(x: w * 0.2, y: h * 0.09)
                } else {
                    Circle().fill(sky == .midnight ? Color.white : Color.yellow)
                        .frame(width: h * 0.16, height: h * 0.16)
                        .position(x: w * 0.8, y: h * (sky == .sunset ? 0.54 : 0.21))
                    if sky == .midnight {
                        ForEach(0..<18, id: \.self) { i in
                            Rectangle().fill(Color.white.opacity(0.7)).frame(width: 2, height: 2)
                                .position(x: w * CGFloat(i * 47 % 97) / 97, y: h * CGFloat(i * 29 % 53) / 100)
                        }
                    }
                    Path { path in
                        for i in 0..<23 {
                            let height = h * CGFloat((i * 13 % 9) + 2) / 65
                            path.addRect(CGRect(x: CGFloat(i) * w / 23, y: h * 0.76 - height,
                                                width: w / 23 + 1, height: height))
                        }
                    }.fill(Color.black.opacity(0.46))
                }
                Rectangle().fill(Color(white: 0.105)).frame(height: h * 0.24).offset(y: h * 0.76)
                Rectangle().fill(Color.white.opacity(0.3)).frame(height: 1).offset(y: h * 0.76)
            }
        }.background(.black).clipped()
    }
}

// Crop to the least significant seconds digit. Complementary digit masks expose
// one of two pixel-aligned poses while the system owns the timer.
private struct Tick: View {
    let start: Date
    let font: String
    let size: CGFloat

    var body: some View {
        Text(timerInterval: start...start.addingTimeInterval(28800), countsDown: false)
            .font(.custom(font, fixedSize: size))
            .environment(\.locale, Locale(identifier: "en_US_POSIX"))
            .environment(\.layoutDirection, .leftToRight)
            .lineLimit(1).fixedSize()
            .frame(width: size, height: font == "IslandMotion-Regular" ? size * 0.6 : size, alignment: .trailing).clipped()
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
                if live && dash.drive != .park {
                    Sprite(build: dash.build)
                } else {
                    Sprite(build: dash.build)
                        .offset(y: dash.drive != .park && frame % (dash.drive == .idle ? 2 : 6) == 0 ? -lift : 0)
                }
                Lamps(build: dash.build, blink: live || frame % 12 < 6, u: unit)
            }
            .frame(width: width, height: height)
            .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
            if dash.drive == .cruise {
                road(proxy.size.width, max(10, unit * 15))
                    .position(x: proxy.size.width / 2, y: proxy.size.height / 2 + 20.7 * unit)
            }
        }
        .clipped().accessibilityElement(children: .ignore).accessibilityLabel(dash.build.vehicle.name)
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
            Motor(dash: dash, live: live, frame: frame)
        }.clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
