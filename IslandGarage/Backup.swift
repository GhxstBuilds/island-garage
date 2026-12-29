import SwiftUI
import UniformTypeIdentifiers

private struct GarageDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.json]
    let data: Data
    init(_ garage: GarageData) throws {
        data = try JSONEncoder().encode(garage)
    }
    init(configuration: ReadConfiguration) throws {
        guard let bytes = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        data = bytes
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

@MainActor
struct BackupControls: View {
    @ObservedObject var garage: Garage
    @State private var file: GarageDocument?
    @State private var exporting = false
    @State private var importing = false
    @State private var candidate: GarageData?

    var body: some View {
        Section {
            Button { export() } label: { Label("Save backup", systemImage: "square.and.arrow.up") }
                .fileExporter(isPresented: $exporting, document: file, contentType: .json,
                              defaultFilename: "Island Garage") { result in
                    if case .failure(let error) = result { garage.message = error.localizedDescription }
                }
            Button { importing = true } label: { Label("Restore backup", systemImage: "square.and.arrow.down") }
                .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
                    do {
                        let url = try result.get()
                        let scoped = url.startAccessingSecurityScopedResource()
                        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                        let handle = try FileHandle(forReadingFrom: url)
                        defer { try? handle.close() }
                        let bytes = try handle.read(upToCount: 512_001) ?? Data()
                        candidate = try GarageData.backup(from: bytes)
                    } catch {
                        garage.message = "Couldn’t read this garage backup. Your garage hasn’t changed."
                    }
                }
                .confirmationDialog("Replace your garage?", isPresented: Binding(
                    get: { candidate != nil }, set: { if !$0 { candidate = nil } }
                ), titleVisibility: .visible, presenting: candidate) { saved in
                    Button("Replace garage", role: .destructive) {
                        garage.mutate { $0.load(saved) }
                    }
                } message: { saved in
                    Text("Restore \(saved.dash.build.vehicle.name) and \(saved.slots.compactMap { $0 }.count) saved slots? This replaces your current builds, favorites, mileage and display settings.")
                }
        } header: {
            Text("Garage backup")
        } footer: {
            Text("Save a copy to Files before reinstalling. Your Live Activity and reminder stay on this phone.")
        }
    }

    private func export() {
        do {
            var snapshot = garage.data
            snapshot.settle(Date())
            file = try GarageDocument(snapshot)
            exporting = true
        } catch {
            garage.message = error.localizedDescription
        }
    }
}
