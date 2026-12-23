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
                Text("Choose the file you saved from Profile, under Backup. Nothing was changed.")
            }
    }
}

struct YourDataSection: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var cloud: CloudBackup
    @State private var askAboutCopy = false
    @State private var askToDelete = false
    @State private var exporting = false
    @State private var restoring = false
    @State private var exportFailed = false
    @State private var restoreFailed = false
    @State private var file: BackupFile?

    private var backsUp: Binding<Bool> {
        Binding(get: { cloud.isOn }, set: { on in
            if !on { cloud.turnOff() } else if cloud.copy != nil { askAboutCopy = true } else { cloud.turnOn(store) }
        })
    }

    var body: some View {
        Section {
            Toggle(isOn: backsUp) { Label("Back up to iCloud", systemImage: "icloud") }
                .tint(.brand)
                .confirmationDialog("There is already a backup in iCloud", isPresented: $askAboutCopy, titleVisibility: .visible) {
                    Button("Restore it to this iPhone") { restoreFailed = !cloud.restore(to: store) }
                    Button("Replace it with this iPhone", role: .destructive) { cloud.turnOn(store) }
                } message: {
                    Text("\(cloud.copy.flatMap { store.describeBackup($0.data) } ?? "") Restoring replaces everything in the app now.")
                }
                .alert("That backup can't be read", isPresented: $restoreFailed) { Button("OK") {} } message: { Text("Update Bunny Plate and try again. Nothing was changed.") }
            if let problem = cloud.problem { Text(problem.message).font(.footnote).foregroundStyle(Color(hex: 0xB3261E)) }
            if let copy = cloud.copy {
                LabeledContent("Last backup", value: copy.date.formatted(date: .abbreviated, time: .shortened))
                Button("Delete iCloud backup", role: .destructive) { askToDelete = true }
                    .confirmationDialog("Delete your iCloud backup?", isPresented: $askToDelete, titleVisibility: .visible) {
                        Button("Delete backup", role: .destructive) { cloud.delete() }
                    } message: { Text("What's on this iPhone stays. If you lose it, you can't get your data back.") }
            }
            Button {
                file = store.backupData().map(BackupFile.init)
                if file == nil { exportFailed = true } else { exporting = true }
            } label: { Label("Save a backup file", systemImage: "square.and.arrow.down") }
                .fileExporter(isPresented: $exporting, document: file, contentType: .json, defaultFilename: "Bunny Plate backup") { result in
                    if case .failure = result { exportFailed = true }
                }
                .alert("The backup wasn't saved", isPresented: $exportFailed) { Button("OK") {} } message: { Text("Please try again, or choose another place.") }
            Button { restoring = true } label: { Label("Restore a backup file", systemImage: "arrow.counterclockwise") }
                .modifier(RestoreBackup(isPresented: $restoring))
        } footer: {
            Text("Everything you enter is saved on this iPhone. No account needed. Turn on iCloud backup to get it back if you lose or change your phone. It goes to your own iCloud, where we can't see it, each time you leave the app. You need to be signed in to iCloud. A backup file contains your weight and meals, so keep it somewhere private.")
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
