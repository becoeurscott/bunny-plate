import PhotosUI
import SwiftUI
import Vision

/// Reads the text of a photo on the phone. Nothing is uploaded.
enum ReceiptReader {
    static func lines(in data: Data) async throws -> [String] {
        try await Task.detached(priority: .userInitiated) {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = false // it would "correct" shop abbreviations
            try VNImageRequestHandler(data: data).perform([request])
            return (request.results ?? []).sorted { $0.boundingBox.midY > $1.boundingBox.midY }.compactMap { $0.topCandidates(1).first?.string }
        }.value
    }
}

/// Take or choose a photo of a receipt, check what was found, and put it in the pantry.
struct ReceiptView: View {
    private enum Step { case start, reading, check, failed(String), done }

    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var step: Step = .start
    @State private var photo: PhotosPickerItem?
    @State private var camera = false
    @State private var found: [Receipt.Found] = []

    private var protein: Double { found.reduce(0) { $0 + $1.food.packProtein * Double($1.packs) } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    switch step {
                    case .start: start(nil)
                    case .failed(let why): start(why)
                    case .reading:
                        SproutClipView(.shopping, size: 200)
                        ProgressView("Reading your receipt…").font(.headline)
                    case .check: check
                    case .done: done
                    }
                }
                .foregroundStyle(Color.ink)
                .frame(maxWidth: .infinity)
                .padding(16)
            }
            .joyBackground(.sky)
            .navigationTitle("Scan a receipt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Close") { dismiss() } } }
            .fullScreenCover(isPresented: $camera) {
                CameraView { image in
                    camera = false
                    if let data = image?.jpegData(compressionQuality: 0.9) { Task { await read(data) } }
                }
                .ignoresSafeArea()
            }
            .onChange(of: photo) { _, item in
                guard let item else { return }
                photo = nil
                Task {
                    step = .reading
                    if let data = try? await item.loadTransferable(type: Data.self) { await read(data) } else { step = .failed("That photo couldn't be opened. Try another one.") }
                }
            }
        }
    }

    @ViewBuilder private func start(_ problem: String?) -> some View {
        SproutClipView(.shopping, size: 200)
        Text("What did you buy?").font(.system(.title2, design: .rounded, weight: .heavy))
        Text("Take a photo of your shop receipt. We find the foods and add up their protein.").font(.subheadline).opacity(0.75).multilineTextAlignment(.center)
        if let problem { Label(problem, systemImage: "exclamationmark.circle.fill").font(.subheadline.weight(.semibold)).joyCard(.butter) }
        if UIImagePickerController.isSourceTypeAvailable(.camera) { Button("Take a photo") { camera = true }.buttonStyle(.primary) }
        PhotosPicker("Choose a photo", selection: $photo, matching: .images).buttonStyle(.secondary)
        Label("Your iPhone reads the photo. It isn't saved or sent anywhere.", systemImage: "lock.fill").font(.footnote).opacity(0.7)
    }

    @ViewBuilder private var check: some View {
        VStack(spacing: 2) {
            Text("\(protein.rounded().clean) g").font(.system(size: 52, weight: .heavy, design: .rounded)).monospacedDigit().contentTransition(.numericText())
            Text("of protein, about \(max(protein / Double(max(store.targets.protein, 1)), 0.1).formatted(.number.precision(.fractionLength(0...1)))) days for you").font(.subheadline.weight(.semibold)).opacity(0.75)
        }
        .frame(maxWidth: .infinity).joyCard(.mint)
        Text("Is this right? Change the number of packs, or take a food off with the minus.").font(.subheadline).opacity(0.75).frame(maxWidth: .infinity, alignment: .leading)
        ForEach($found) { $item in
            HStack(spacing: 12) {
                Text(item.food.emoji).font(.title).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.food.name).font(.system(.headline, design: .rounded))
                    Text("\((item.food.packProtein * Double(item.packs)).rounded().clean) g protein · counted as \(store.profile.unit.shopAmount(item.food.pack * Double(item.packs), item.food.unit))").font(.caption).opacity(0.7)
                }
                Spacer(minLength: 0)
                PackPicker(name: item.food.name, packs: item.packs) { n in
                    if n > 0 { item.packs = min(n, 20) } else { found.removeAll { $0.id == item.id } }
                }
            }
            .joyCard(.white, padding: 10)
        }
        Menu {
            ForEach(Foods.list.filter { f in !found.contains { $0.food == f } }) { f in Button(f.emoji + " " + f.name) { found.append(.init(food: f, packs: 1)) } }
        } label: { Label("Add something we missed", systemImage: "plus").font(.headline).frame(minHeight: 44) }
        Button("Put these in my pantry") {
            store.bought(found)
            step = .done
        }
        .buttonStyle(.primary).disabled(found.isEmpty)
        Text("Pack sizes are typical ones, so the protein is an estimate.").font(.caption).foregroundStyle(.secondary)
    }

    @ViewBuilder private var done: some View {
        SproutClipView(.trophy, size: 200)
        Text("In your pantry!").font(.system(.title2, design: .rounded, weight: .heavy))
        Text("These foods are off your shopping list. Want to cook with them?").font(.subheadline).opacity(0.75).multilineTextAlignment(.center)
        NavigationLink("See recipes") { FoodRecipesView() }.buttonStyle(.primary)
        Button("Scan another receipt") { found = []; step = .start }.buttonStyle(.secondary)
    }

    private func read(_ data: Data) async {
        step = .reading
        do {
            found = Receipt.foods(in: try await ReceiptReader.lines(in: data))
            step = found.isEmpty ? .failed("We didn't find foods we know. Try a sharper photo in good light, with the receipt flat.") : .check
        } catch { step = .failed("We couldn't read that photo. Try another one.") }
    }
}

private struct CameraView: UIViewControllerRepresentable {
    let onPhoto: (UIImage?) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(onPhoto) }
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let c = UIImagePickerController()
        c.sourceType = .camera
        c.delegate = context.coordinator
        return c
    }
    func updateUIViewController(_: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onPhoto: (UIImage?) -> Void
        init(_ onPhoto: @escaping (UIImage?) -> Void) { self.onPhoto = onPhoto }
        func imagePickerController(_: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            // Redrawn upright, because the reader ignores the photo's rotation.
            let photo = info[.originalImage] as? UIImage
            onPhoto(photo.map { p in UIGraphicsImageRenderer(size: p.size).image { _ in p.draw(at: .zero) } })
        }
        func imagePickerControllerDidCancel(_: UIImagePickerController) { onPhoto(nil) }
    }
}
