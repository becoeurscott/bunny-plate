import XCTest
@testable import EatSmart

@MainActor
final class CommunityTests: XCTestCase {
    func testShortCountNeverSaysMoreThanTheRealNumber() {
        XCTAssertEqual([1, 950, 1_000, 9_999, 10_000, 10_490, 1_250_000].map(Community.short), ["1", "950", "1K", "9.9K", "10K", "10.4K", "1.2M"])
    }

    func testReadsTheServerAndKeepsTheCopyWhenItFails() async {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + "/community.json")
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()); Answers.byTable = [:] }
        let c = URLSessionConfiguration.ephemeral
        c.protocolClasses = [Answers.self]
        let session = URLSession(configuration: c)

        Answers.byTable = ["community": #"[{"user_count":10000}]"#, "reviews": #"[{"name":"A","stars":4,"text":"T","source":"S"}]"#]
        let server = CommunityServer(session: session, file: file)
        XCTAssertTrue(server.community.isEmpty)
        await server.refresh()
        let expected = Community(userCount: 10_000, reviews: [UserReview(name: "A", stars: 4, text: "T", source: "S")])
        XCTAssertEqual(server.community, expected)

        Answers.byTable = ["community": #"[{"user_count":5}]"#] // reviews fail
        await server.refresh()
        XCTAssertEqual(server.community, expected)
        XCTAssertEqual(CommunityServer(session: session, file: file).community, expected, "kept for offline")

        Answers.byTable = ["community": #"[{"user_count":0}]"#, "reviews": "[]"]
        await server.refresh()
        XCTAssertTrue(server.community.isEmpty, "the dashboard can take it away again")
    }
}

private final class Answers: URLProtocol {
    static var byTable: [String: String] = [:]
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        let body = Self.byTable[request.url!.lastPathComponent]
        client?.urlProtocol(self, didReceive: HTTPURLResponse(url: request.url!, statusCode: body == nil ? 500 : 200, httpVersion: nil, headerFields: nil)!, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data((body ?? "").utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}
