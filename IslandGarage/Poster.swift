import SwiftUI

private struct BuildCard: View {
    let dash: Dash
    var body: some View {
        let car = dash.build.vehicle
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Wordmark()
                Spacer()
                Plate(build: dash.build)
            }
            Spacer()
            Text("\(String(car.year))   /   \(car.make.uppercased())   /   \(car.country)")
                .readout(14).foregroundColor(.turbo)
            Text(car.shortName).font(.system(size: 36, weight: .black, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.48)
            ScenePanel(dash: dash).frame(height: 172)
            HStack {
                stat("POWER", "\(car.horsepower) HP")
                Spacer()
                stat("0–60 MPH", String(format: "%.1f S", car.zeroToSixty))
                Spacer()
                stat("TOP SPEED", "\(car.topSpeedMph) MPH")
            }
            Divider().overlay(Color.white.opacity(0.25))
            Text("\(car.engine)    /    \(car.drivetrain)    /    \(dash.build.paintId)").readout(12)
        }.padding(24).frame(width: 400, height: 500).foregroundColor(.white)
            .background(LinearGradient(colors: [.surface, .asphalt], startPoint: .top, endPoint: .bottom))
            .environment(\.colorScheme, .dark)
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).readout().foregroundColor(.turbo)
            Text(value).readout(18)
        }
    }
}

@MainActor
struct PosterSheet: View {
    let dash: Dash
    @State private var card: Image?
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                if let card {
                    card.resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 18))
                    ShareLink(item: card, preview: SharePreview(dash.build.vehicle.name, image: card)) {
                        Label("Share build card", systemImage: "square.and.arrow.up")
                            .font(.headline).frame(maxWidth: .infinity)
                    }.buttonStyle(.borderedProminent).controlSize(.large).foregroundColor(.asphalt)
                } else {
                    Text("Couldn’t render this build. Close and try again.")
                }
            }.padding().navigationTitle("Build card").navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("Done") { dismiss() } }
                .onAppear {
                    let renderer = ImageRenderer(content: BuildCard(dash: dash))
                    renderer.scale = 3
                    if let image = renderer.uiImage { card = Image(uiImage: image) }
                }
        }
    }
}
