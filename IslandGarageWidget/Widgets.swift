import SwiftUI
import WidgetKit
import AppIntents

@main
struct IslandGarageWidgetBundle: WidgetBundle {
    var body: some Widget {
        IslandGarageLiveActivity()
        GarageWidget()
    }
}

struct GarageWidget: Widget {
    private let kind = "GarageShowcase"
    private let families: [WidgetFamily] = [.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline]


    var body: some WidgetConfiguration {
        if #available(iOS 17.0, *) {
            return AppIntentConfiguration(kind: kind, intent: Setup.self, provider: ConfiguredProvider()) { entry in
                Showcase(entry: entry)
                    .containerBackground(for: .widget) { Color(white: 0.06) }
            }
            .configurationDisplayName("Island Garage")
            .description("Edit to customize your ride.")
            .supportedFamilies(families)
        } else {
            return StaticConfiguration(kind: kind, provider: StockProvider()) { entry in
                Showcase(entry: entry).padding(6).background(Color(white: 0.06))
            }
            .configurationDisplayName("Island Garage")
            .description("The factory Elantra N Line.")
            .supportedFamilies(families)
        }
    }
}

struct GarageEntry: TimelineEntry {
    var date = Date()
    var dash = Dash(scenery: .auto)

    func schedule() -> Timeline<GarageEntry> {
        let calendar = Calendar.current
        let hour = calendar.dateInterval(of: .hour, for: date)?.start ?? date
        let upcoming = (1...24).map { GarageEntry(date: hour.addingTimeInterval(Double($0 * 3600)), dash: dash) }
        return Timeline(entries: [self] + upcoming, policy: .atEnd)
    }
}

struct StockProvider: TimelineProvider {
    func placeholder(in context: Context) -> GarageEntry { GarageEntry() }
    func getSnapshot(in context: Context, completion: @escaping (GarageEntry) -> Void) { completion(GarageEntry()) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<GarageEntry>) -> Void) {
        completion(GarageEntry().schedule())
    }
}

private struct Showcase: View {
    @Environment(\.widgetFamily) private var family
    let entry: GarageEntry
    var body: some View {
        let v = entry.dash.build.vehicle
        switch family {
        case .accessoryInline:
            Label("\(v.shortName) · \(v.horsepower) HP", systemImage: "car.fill")
        case .accessoryRectangular:
            HStack {
                scene
                Text(v.shortName).font(.caption.bold()).minimumScaleFactor(0.65)
            }
        default:
            VStack(alignment: .leading, spacing: 5) {
                Text(v.name).font(.headline).lineLimit(1).minimumScaleFactor(0.52)
                scene
                Text("\(String(v.year))   /   \(v.horsepower) HP   /   \(v.drivetrain)")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.cyan).lineLimit(1).minimumScaleFactor(0.6)
            }.foregroundColor(.white)
        }
    }

    private var scene: some View { ScenePanel(dash: entry.dash, date: entry.date) }
}
