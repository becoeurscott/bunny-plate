import SwiftUI
import UniformTypeIdentifiers

struct BackupFile: FileDocument {
    static let readableContentTypes: [UTType] = [.json]
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

/// Opens a backup file, says whose it is, and restores it after a yes.
struct RestoreBackup: ViewModifier {
    @EnvironmentObject private var store: AppStore
    @Binding var isPresented: Bool
    @State private var found: Data?
    @State private var summary = ""
    @State private var failed = false

    func body(content: Content) -> some View {
        content
            .fileImporter(isPresented: $isPresented, allowedContentTypes: [.json]) { result in
                guard case .success(let url) = result else { return }
                let allowed = url.startAccessingSecurityScopedResource()
                defer { if allowed { url.stopAccessingSecurityScopedResource() } }
                if let data = try? Data(contentsOf: url), let text = store.describeBackup(data) {
                    summary = text
                    found = data
                } else {
                    failed = true
                }
            }
            .alert("Restore this backup?", isPresented: Binding(get: { found != nil }, set: { if !$0 { found = nil } }), presenting: found) { data in
                Button("Restore", role: store.onboarded ? .destructive : nil) { if !store.restoreBackup(data) { failed = true } }
                Button("Cancel", role: .cancel) {}
            } message: { _ in
                Text(store.onboarded ? "\(summary) It replaces everything in the app now." : summary)
            }
            .alert("That isn't a Bunny Plate backup", isPresented: $failed) {
                Button("OK") {}
            } message: {
                Text("Choose the file you saved from Profile, under Your data. Nothing was changed.")
            }
    }
}

struct YourDataSection: View {
    @EnvironmentObject private var store: AppStore
    @State private var exporting = false
    @State private var restoring = false
    @State private var exportFailed = false
    @State private var file: BackupFile?

    var body: some View {
        Section {
            Button {
                file = store.backupData().map(BackupFile.init)
                if file == nil { exportFailed = true } else { exporting = true }
            } label: { Label("Save a backup", systemImage: "square.and.arrow.down") }
                .fileExporter(isPresented: $exporting, document: file, contentType: .json, defaultFilename: "Bunny Plate backup") { result in
                    if case .failure = result { exportFailed = true }
                }
                .alert("The backup wasn't saved", isPresented: $exportFailed) { Button("OK") {} } message: { Text("Please try again, or choose another place.") }
            Button { restoring = true } label: { Label("Restore a backup", systemImage: "arrow.counterclockwise") }
                .modifier(RestoreBackup(isPresented: $restoring))
        } header: {
            Label("Your data", systemImage: "lock.iphone")
                .font(.system(.headline, design: .rounded, weight: .bold))
                .foregroundStyle(Color(hex: 0x1B5E9B))
                .textCase(nil)
        } footer: {
            Text("Everything you enter stays on this iPhone and in your own iPhone backups. No account, no server. A backup file contains your weight and meals, so keep it somewhere private. Use it to move to a new phone.")
        }
    }
}

/// A number the person types themselves. It starts empty, so nobody continues with made-up values.
struct EntryRow: View {
    @EnvironmentObject private var store: AppStore
    let label: String
    let unit: String
    let key: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        Card {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(label).font(.subheadline).foregroundStyle(.secondary)
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        TextField("–", text: $text)
                            .keyboardType(.decimalPad)
                            .font(.title2.weight(.bold)).monospacedDigit()
                            .frame(width: 90)
                            .focused($focused)
                            .accessibilityLabel(label)
                        Text(unit).font(.title3.weight(.semibold)).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if store.profile.entered?.contains(key) == true {
                    Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(Color.brand).accessibilityLabel("Filled in")
                } else {
                    Text("\(range.lowerBound.clean) to \(range.upperBound.clean)").font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { focused = true }
        .onAppear { if store.profile.entered?.contains(key) == true { text = value.clean } }
        .onChange(of: text) {
            if let n = Double(text.replacingOccurrences(of: ",", with: ".")), range.contains(n) {
                if n != value { value = n }
                store.markEntered(key, true)
            } else {
                store.markEntered(key, false)
            }
        }
    }
}

/// Height in feet and inches, typed as two small numbers.
struct FeetEntryRow: View {
    @EnvironmentObject private var store: AppStore
    @State private var feet = ""
    @State private var inches = ""
    @FocusState private var field: Int?

    var body: some View {
        Card {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Height").font(.subheadline).foregroundStyle(.secondary)
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        box($feet, 0, "Feet")
                        Text("ft").font(.title3.weight(.semibold)).foregroundStyle(.secondary).padding(.trailing, 10)
                        box($inches, 1, "Inches")
                        Text("in").font(.title3.weight(.semibold)).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if store.profile.entered?.contains("height") == true {
                    Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(Color.brand).accessibilityLabel("Filled in")
                } else {
                    Text("4 ft 3 to 7 ft 3").font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .onAppear {
            guard store.profile.entered?.contains("height") == true else { return }
            let (f, i) = Units.feetAndInches(store.profile.heightCm)
            feet = "\(f)"
            inches = "\(i)"
        }
        .onChange(of: feet) { if feet.count == 1, inches.isEmpty, field == 0 { field = 1 }; update() }
        .onChange(of: inches) { update() }
    }

    private func box(_ text: Binding<String>, _ index: Int, _ name: String) -> some View {
        TextField("–", text: text)
            .keyboardType(.numberPad)
            .font(.title2.weight(.bold)).monospacedDigit()
            .frame(width: 40)
            .focused($field, equals: index)
            .accessibilityLabel(name)
    }

    private func update() {
        guard let f = Int(feet), let i = Int(inches), (0...11).contains(i), (51...87).contains(f * 12 + i) else { return store.markEntered("height", false) }
        // Keep the exact centimetres when the same height is only shown again.
        if Units.feetAndInches(store.profile.heightCm) != (f, i) { store.profile.heightCm = Units.cm(feet: f, inches: i) }
        store.markEntered("height", true)
    }
}
