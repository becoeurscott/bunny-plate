import Foundation

/// What a real person wrote about Bunny Plate.
struct UserReview: Codable, Hashable {
    var name: String
    var stars: Int
    var text: String
    /// Where it was written, such as "App Store".
    var source: String
}

/// How many people use the app and what they say. Both are edited in the server's dashboard
/// (tables "community" and "reviews"), so they change without an app update.
struct Community: Codable, Equatable {
    var userCount = 0
    var reviews: [UserReview] = []

    /// With nothing real to show, setup skips the page.
    var isEmpty: Bool { userCount <= 0 && reviews.isEmpty }

    /// "950", "10K", "10.4K". Rounded down, so it never says more than the real number.
    static func short(_ count: Int) -> String {
        count.formatted(.number.notation(.compactName).precision(.fractionLength(0...1)).rounded(rule: .down).locale(Locale(identifier: "en_US")))
    }
}

/// Downloads the user count and the reviews. Nothing about the person is sent.
@MainActor
final class CommunityServer: ObservableObject {
    @Published private(set) var community: Community

    private static let records = "https://bunnyplate.api.ebenezerdreamstudio.com/api/database/records/"
    private let session: URLSession
    private let file: URL

    init(session: URLSession = URLSession(configuration: .ephemeral),
         file: URL = URL.applicationSupportDirectory.appendingPathComponent("Community/community.json")) {
        self.session = session
        self.file = file
        community = (try? JSONDecoder().decode(Community.self, from: Data(contentsOf: file))) ?? Community()
        #if DEBUG
        if Self.sample { community = Community(userCount: 10_000, reviews: (1...5).map {
            UserReview(name: "Sample \($0)", stars: 5, text: "This is sample text. A real person's words go here.", source: "Sample, not a real review")
        }) }
        #endif
    }

    #if DEBUG
    /// To see the page before there are reviews. Never in the released app.
    private static var sample: Bool { ProcessInfo.processInfo.environment["EATSMART_REVIEWS"] == "sample" }
    #endif

    /// Keeps what is on the phone when the server can't be reached.
    func refresh() async {
        #if DEBUG
        if Self.sample { return }
        #endif
        struct Row: Decodable { let user_count: Int }
        do {
            async let rows: [Row] = get("community?select=user_count")
            async let reviews: [UserReview] = get("reviews?select=name,stars,text,source&order=sort_order.asc,id.asc")
            let new = try await Community(userCount: rows.first?.user_count ?? 0, reviews: reviews)
            guard new != community else { return }
            community = new
            try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? JSONEncoder().encode(new).write(to: file, options: .atomic)
        } catch {}
    }

    private func get<T: Decodable>(_ path: String) async throws -> T {
        var request = URLRequest(url: URL(string: Self.records + path)!, timeoutInterval: 20)
        request.setValue("Bearer " + RecipeServer.publicKey, forHTTPHeaderField: "Authorization")
        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(T.self, from: data)
    }
}
