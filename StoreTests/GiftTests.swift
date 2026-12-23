import XCTest
@testable import EatSmart

private final class GiftStub: URLProtocol {
    static var answers: [String: String] = [:]
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        var data = Data()
        if let s = request.httpBodyStream {
            s.open(); var b = [UInt8](repeating: 0, count: 2048)
            while case let n = s.read(&b, maxLength: b.count), n > 0 { data.append(contentsOf: b[0..<n]) }
        }
        let action = (try? JSONDecoder().decode([String: String].self, from: data))?["action"] ?? ""
        guard let answer = Self.answers[action] else { client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet)); return }
        client?.urlProtocol(self, didReceive: HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(answer.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

@MainActor
final class GiftTests: XCTestCase {
    private var box: UserDefaults!
    override func setUp() async throws { box = UserDefaults(suiteName: "gift.tests"); box.removePersistentDomain(forName: "gift.tests"); GiftStub.answers = [:] }
    override func tearDown() async throws { box.removePersistentDomain(forName: "gift.tests") }

    private func gift() -> Gift {
        let c = URLSessionConfiguration.ephemeral; c.protocolClasses = [GiftStub.self]
        return Gift(saved: box, address: URL(string: "https://example.com/gift")!, session: URLSession(configuration: c))
    }

    func testHiddenWhileTheServerCannotSendCodes() async {
        let g = gift(); await g.check(); XCTAssertFalse(g.available)
        GiftStub.answers["status"] = #"{"error":"not found"}"#; await g.check(); XCTAssertFalse(g.available)
        GiftStub.answers["status"] = #"{"result":"ok"}"#; await g.check(); XCTAssertTrue(g.available)
    }

    func testStepsInOrderThenEndsForGood() async throws {
        GiftStub.answers = ["status": #"{"result":"ok"}"#, "send": #"{"result":"ok"}"#, "verify": #"{"result":"wrong"}"#, "claim": #"{"result":"ok","seconds":300}"#]
        let g = gift(); await g.check()
        try await g.send(to: " sam@example.com "); XCTAssertEqual(g.step, .code); XCTAssertEqual(g.email, "sam@example.com")
        do { try await g.verify("000000"); XCTFail("wrong code") } catch {}
        XCTAssertEqual(g.step, .code)
        GiftStub.answers["verify"] = #"{"result":"ok","token":"t"}"#
        try await g.verify("123456"); XCTAssertEqual(g.step, .terms); XCTAssertNil(g.ends, "the time starts only after the terms")
        try await g.accept(); XCTAssertEqual(g.step, .price)
        let end = try XCTUnwrap(g.ends); XCTAssertEqual(end.timeIntervalSinceNow, 300, accuracy: 3)
        XCTAssertEqual(gift().step, .price, "still there after reopening the app")
        g.finishIfOver(now: end.addingTimeInterval(-1)); XCTAssertEqual(g.step, .price)
        g.finishIfOver(now: end); XCTAssertEqual(g.step, .over); XCTAssertFalse(g.available)
        box.set(Date().addingTimeInterval(-1), forKey: "gift.ends")
        let later = gift(); await later.check()
        XCTAssertEqual(later.step, .over); XCTAssertFalse(later.available, "it doesn't come back")
    }

    func testUsedEmailGetsNoSecondGift() async throws {
        GiftStub.answers = ["send": #"{"result":"used"}"#]
        let g = gift()
        do { try await g.send(to: "sam@example.com"); XCTFail("used") } catch {}
        XCTAssertEqual(g.step, .email)
    }
}
