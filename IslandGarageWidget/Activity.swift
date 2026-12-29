import ActivityKit
import SwiftUI
import WidgetKit

struct IslandGarageLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: GarageAttributes.self) { context in
            Banner(dash: context.state)
                .padding(12)
                .activityBackgroundTint(Color(white: 0.06))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let dash = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    if dash.hud != .minimal {
                        Text(dash.pit ? "⚡ PIT STOP" : dash.hud == .mode ? String(dash.build.vehicle.year) : dash.label)
                            .font(.caption2.bold()).foregroundColor(.cyan)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    HUD(dash: dash)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Banner(dash: dash, expanded: true)
                }
            } compactLeading: {
                Motor(dash: dash, live: true, compact: true).frame(width: 46, height: 23)
            } compactTrailing: {
                HUD(dash: dash, compact: true).frame(maxWidth: dash.hud == .minimal ? 1 : 48)
            } minimal: {
                Sprite(build: dash.build).frame(width: 26, height: 14)
            }
            .keylineTint(dash.low ? .orange : .cyan)
        }
    }
}

private struct Banner: View {
    let dash: Dash
    var expanded = false
    var body: some View {
        VStack(spacing: 5) {
            if dash.hud != .minimal {
                HStack {
                    Text(dash.build.vehicle.name).font(.system(size: 14, weight: .bold))
                    Spacer(minLength: 3)
                    if !expanded && dash.hud != .fuel { HUD(dash: dash) }
                }
            }
            ScenePanel(dash: dash, live: true).frame(height: expanded ? 58 : 72)
            if dash.hud != .minimal {
                HStack {
                    Plate(build: dash.build)
                    Spacer(minLength: 3)
                    if !expanded && dash.hud != .mode { Text(dash.label).foregroundColor(.cyan) }
                    if dash.showFuelGauge && (!expanded || dash.hud != .fuel || dash.low || dash.pit) {
                        Fuel(dash: dash)
                    }
                }.font(.system(size: 11, weight: .bold, design: .monospaced))
            }
        }.foregroundColor(.white).lineLimit(1).minimumScaleFactor(0.6)
    }
}
