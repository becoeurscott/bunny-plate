import Foundation

/// The gift on the paywall: an email, a code, the terms, then five minutes at the gift price.
/// The server checks the code and keeps the time, so each address gets one gift.
@MainActor
final class Gift: ObservableObject {
    enum Step { case email, code, terms, price, over }
    struct Problem: LocalizedError { let errorDescription: String? }
    private struct Answer: Decodable { let result: String; let token: String?; let seconds: Int? }

    @Published private(set) var step = Step.email
    @Published private(set) var ends: Date?
    /// The gift stays hidden while the server can't send codes, and once this phone's five minutes are over.
    @Published private(set) var available = false
    private(set) var email = ""
    private var token = ""
    private let saved: UserDefaults
    private let address: URL
    private let session: URLSession

    init(saved: UserDefaults? = nil, address: URL? = nil, session: URLSession = URLSession(configuration: .ephemeral)) {
        var box = UserDefaults.standard
        var url = URL(string: "https://bunnyplate.api.ebenezerdreamstudio.com/functions/gift-offer")!
        #if DEBUG
        let env = ProcessInfo.processInfo.environment
        if let suite = env["EATSMART_SUITE"], let test = UserDefaults(suiteName: suite) { box = test }
        if let test = env["EATSMART_GIFT_URL"].flatMap(URL.init) { url = test }
        #endif
        self.saved = saved ?? box
        self.address = address ?? url
        self.session = session
        ends = self.saved.object(forKey: "gift.ends") as? Date
        if let ends { step = ends > Date() ? .price : .over; available = ends > Date() }
    }

    func check() async {
        guard ends == nil else { return }
        available = (try? await ask(["action": "status"]))?.result == "ok"
    }

    func send(to address: String) async throws {
        let address = address.trimmingCharacters(in: .whitespacesAndNewlines)
        switch try await ask(["action": "send", "email": address]).result {
        case "ok": email = address; step = .code
        case "wait" where address == email: step = .code; throw Problem(errorDescription: "We just sent a code. You can ask for a new one in a minute.")
        case "wait": email = address; step = .code
        case "email": throw Problem(errorDescription: "Check that email address and try again.")
        case "used": throw Problem(errorDescription: "This email has already opened its gift.")
        case "limit": throw Problem(errorDescription: "Too many codes were asked for. Please try again later.")
        default: throw Problem(errorDescription: "We couldn't send the code. Please try again.")
        }
    }

    func changeEmail() { step = .email }

    func verify(_ code: String) async throws {
        let answer = try await ask(["action": "verify", "email": email, "code": code])
        switch answer.result {
        case "ok": token = answer.token ?? ""; step = .terms
        case "wrong": throw Problem(errorDescription: "That code isn't right. Check the email and try again.")
        case "expired": throw Problem(errorDescription: "That code no longer works. Ask for a new one.")
        default: throw Problem(errorDescription: "We couldn't check the code. Please try again.")
        }
    }

    /// Accepts the terms and starts the five minutes.
    func accept() async throws {
        let answer = try await ask(["action": "claim", "email": email, "token": token])
        guard answer.result == "ok", let seconds = answer.seconds else {
            throw Problem(errorDescription: answer.result == "used" ? "This email has already opened its gift." : "Something went wrong. Ask for a new code.")
        }
        let end = Date().addingTimeInterval(Double(seconds))
        saved.set(end, forKey: "gift.ends")
        ends = end
        step = .price
    }

    /// Call when the time runs out. The gift doesn't come back.
    func finishIfOver(now: Date = Date()) {
        guard let ends, now >= ends, step != .over else { return }
        step = .over
        available = false
    }

    private func ask(_ body: [String: String]) async throws -> Answer {
        var request = URLRequest(url: address, timeoutInterval: 20)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer " + RecipeServer.publicKey, forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(body)
        do {
            return try JSONDecoder().decode(Answer.self, from: try await session.data(for: request).0)
        } catch { throw Problem(errorDescription: "We can't reach our server. Check your connection and try again.") }
    }
}
