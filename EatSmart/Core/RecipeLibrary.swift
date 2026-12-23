import Foundation

/// What the recipe server last sent. Kept on the phone, so its recipes also work offline.
struct RecipeCatalog: Codable, Equatable {
    var recipes: [Recipe] = []
    /// On the server, but this version of the app can't read them. Hidden, never shown from an older copy:
    /// the part it can't read may be a new allergen.
    var hidden: Set<String> = []
    /// No longer offered. Kept so days already planned or cooked still show their meal.
    var gone: [Recipe] = []

    /// Reads the server's answer. Throws when nothing in it is usable, so the copy on the phone stays.
    static func read(_ data: Data, after old: RecipeCatalog) throws -> RecipeCatalog {
        struct Row: Decodable {
            let id: String?
            let recipe: Recipe?
            private enum Key: CodingKey { case id }
            init(from decoder: Decoder) throws {
                id = try? decoder.container(keyedBy: Key.self).decode(String.self, forKey: .id)
                recipe = (try? Recipe(from: decoder)).flatMap { $0.isSound ? $0 : nil }
            }
        }
        let rows = try JSONDecoder().decode([Row].self, from: data)
        var new = RecipeCatalog(), seen = Set<String>()
        for row in rows {
            guard let id = row.id, seen.insert(id).inserted else { continue }
            if let recipe = row.recipe { new.recipes.append(recipe) } else { new.hidden.insert(id) }
        }
        if new.recipes.isEmpty, !rows.isEmpty { throw URLError(.cannotParseResponse) }
        let current = Set(new.recipes.map(\.id))
        new.gone = (old.recipes + old.gone).filter { !current.contains($0.id) }
        return new
    }
}

/// Every recipe the app knows: the built-in ones, corrected and added to by the server.
/// Change it from the main thread only.
extension SampleData {
    private(set) static var recipes = builtIn
    private static var byID = index(builtIn, [])

    static func recipe(_ id: String) -> Recipe? { byID[id] }

    static func use(_ catalog: RecipeCatalog) {
        let server = Dictionary(catalog.recipes.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let own = Set(builtIn.map(\.id))
        recipes = (builtIn.map { mine in server[mine.id].map { withAnimations($0, from: mine) } ?? mine } + catalog.recipes.filter { !own.contains($0.id) })
            .filter { !catalog.hidden.contains($0.id) }
        byID = index(recipes, catalog.gone + builtIn)
    }

    /// The server may leave out a step's animation. A step that still reads the same keeps the built-in one.
    private static func withAnimations(_ recipe: Recipe, from mine: Recipe) -> Recipe {
        var recipe = recipe
        for i in recipe.steps.indices where recipe.steps[i].action == nil {
            recipe.steps[i].action = mine.steps.first { $0.text == recipe.steps[i].text }?.action
        }
        return recipe
    }

    private static func index(_ listed: [Recipe], _ rest: [Recipe]) -> [String: Recipe] {
        Dictionary((listed + rest).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }
}

/// Downloads recipes. It only asks for the list: nothing about the person is sent.
@MainActor
final class RecipeServer {
    static let address = URL(string: "https://bunnyplate.api.ebenezerdreamstudio.com/api/database/records/recipes?select=*&order=sort_order.asc,id.asc")!
    /// The server's public "anon" key. It can only read published recipes. Never put the admin key here.
    /// While it is empty the app doesn't contact the server.
    static let publicKey = "anon_7919f1df98474bff44ff52975f0e966110d4a847"

    private let key: String
    private let session: URLSession
    private let file: URL
    private(set) var catalog: RecipeCatalog
    private var checked: Date?

    init(key: String = publicKey, session: URLSession = URLSession(configuration: .ephemeral),
         file: URL = URL.applicationSupportDirectory.appendingPathComponent("Recipes/catalog.json")) {
        self.key = key
        self.session = session
        self.file = file
        catalog = (try? JSONDecoder().decode(RecipeCatalog.self, from: Data(contentsOf: file))) ?? RecipeCatalog()
    }

    /// The new catalog, or nil when nothing changed, it was checked within the hour, or the server can't be reached.
    func refresh(now: Date = Date()) async -> RecipeCatalog? {
        guard !key.isEmpty, checked.map({ now.timeIntervalSince($0) > 3600 }) ?? true else { return nil }
        let before = checked
        checked = now
        var request = URLRequest(url: Self.address, timeoutInterval: 20)
        request.setValue("Bearer " + key, forHTTPHeaderField: "Authorization")
        do {
            let (data, response) = try await session.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
            let new = try RecipeCatalog.read(data, after: catalog)
            guard new != catalog else { return nil }
            catalog = new
            try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? JSONEncoder().encode(new).write(to: file, options: .atomic)
            return new
        } catch {
            checked = before // try again next time the app opens
            return nil
        }
    }
}
