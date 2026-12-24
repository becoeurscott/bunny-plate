import XCTest
@testable import EatSmart

@MainActor
final class RemoteConfigTests: XCTestCase {
    private func person(premium: Bool = true, version: String = "1.0", id: String = "11111111-1111-4111-8111-111111111111", isNew: Bool = false) -> RemoteConfig.Person {
        RemoteConfig.Person(premium: premium, version: version, installID: id, isNew: isNew)
    }

    func testVersionsAreComparedAsNumbers() {
        XCTAssertTrue(RemoteConfig.isOlder("1.9", than: "1.10"))
        XCTAssertTrue(RemoteConfig.isOlder("1.0", than: "1.0.1"))
        XCTAssertFalse(RemoteConfig.isOlder("1.0", than: "1.0"))
        XCTAssertFalse(RemoteConfig.isOlder("2", than: "1.9.9"))
        XCTAssertFalse(RemoteConfig.isOlder("1.0.0", than: "1"))
    }

    func testWithNothingFromTheServerTheAppRunsNormally() {
        let config = RemoteConfig()
        XCTAssertNil(config.block(for: person()))
        XCTAssertTrue(config.isOn("meal_planner", for: person()))
    }

    func testOnlyFullAndEmergencyMaintenanceReplaceTheApp() {
        var config = RemoteConfig()
        config.maintenance = .init(active: true, mode: "full", message: "Back at noon.")
        XCTAssertEqual(config.block(for: person()), .maintenance(message: "Back at noon.", eta: nil, urgent: false))
        config.maintenance.mode = "emergency"
        XCTAssertEqual(config.block(for: person()), .maintenance(message: "Back at noon.", eta: nil, urgent: true))
        for mode in ["read_only", "selected", "off"] {
            config.maintenance.mode = mode
            XCTAssertNil(config.block(for: person()), mode)
        }
        config.maintenance = .init(active: false, mode: "full") // scheduled, not started
        XCTAssertNil(config.block(for: person()))
        config.maintenance = .init(active: true, mode: "full", message: "")
        XCTAssertEqual(config.block(for: person()), .maintenance(message: RemoteConfig.usualMessage, eta: nil, urgent: false))
    }

    func testMaintenanceCanBeForSomePeopleAndSkipsStaff() {
        var config = RemoteConfig()
        config.maintenance = .init(active: true, mode: "full", audience: "free")
        XCTAssertNil(config.block(for: person(premium: true)))
        XCTAssertNotNil(config.block(for: person(premium: false)))
        config.maintenance.audience = "premium"
        XCTAssertNotNil(config.block(for: person(premium: true)))
        XCTAssertNil(config.block(for: person(premium: false)))

        let staff = person(id: "22222222-2222-4222-8222-222222222222")
        config.maintenance = .init(active: true, mode: "full", bypass: [RemoteConfig.hash(staff.installID)])
        XCTAssertNil(config.block(for: staff))
        XCTAssertNotNil(config.block(for: person()))
        // The same value Postgres gives for sha256 of this text.
        XCTAssertEqual(RemoteConfig.hash("abc"), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
    }

    func testAnOldVersionIsOnlyBlockedWhenUpdatesAreForced() {
        var config = RemoteConfig()
        config.minVersion = "1.2"
        XCTAssertNil(config.block(for: person(version: "1.0")))
        config.forceUpdate = true
        config.updateURL = "https://apps.apple.com/app/id1"
        config.updateMessage = "Please update."
        XCTAssertEqual(config.block(for: person(version: "1.0")), .update(message: "Please update.", url: URL(string: "https://apps.apple.com/app/id1")))
        XCTAssertNil(config.block(for: person(version: "1.2")))
        XCTAssertNil(config.block(for: person(version: "2.0")))
    }

    func testAFeatureFollowsItsSwitchAndItsRules() {
        var config = RemoteConfig()
        config.flags["shopping_lists"] = .init(enabled: false)
        XCTAssertFalse(config.isOn("shopping_lists", for: person()))
        XCTAssertTrue(config.isOn("something_else", for: person()), "a feature the server doesn't mention is on")

        config.flags["shopping_lists"] = .init(enabled: true, minVersion: "1.1")
        XCTAssertFalse(config.isOn("shopping_lists", for: person(version: "1.0")))
        XCTAssertTrue(config.isOn("shopping_lists", for: person(version: "1.1")))

        config.flags["shopping_lists"] = .init(subscription: "premium")
        XCTAssertFalse(config.isOn("shopping_lists", for: person(premium: false)))
        config.flags["shopping_lists"] = .init(users: "new")
        XCTAssertFalse(config.isOn("shopping_lists", for: person(isNew: false)))
        XCTAssertTrue(config.isOn("shopping_lists", for: person(isNew: true)))
        config.flags["shopping_lists"] = .init(platforms: ["android"])
        XCTAssertFalse(config.isOn("shopping_lists", for: person()))
    }

    func testAPartialReleaseKeepsItsPeopleAsItGrows() {
        let ids = (0..<400).map { _ in UUID().uuidString.lowercased() }
        var config = RemoteConfig()
        func on(_ share: Int) -> Set<String> {
            config.flags["new_home"] = .init(rollout: share)
            return Set(ids.filter { config.isOn("new_home", for: person(id: $0)) })
        }
        let none = on(0), quarter = on(25), half = on(50), all = on(100)
        XCTAssertTrue(none.isEmpty)
        XCTAssertEqual(all.count, ids.count)
        XCTAssertTrue(quarter.isSubset(of: half), "raising the share only adds people")
        XCTAssertTrue((60...140).contains(quarter.count), "about a quarter of 400, got \(quarter.count)")
        XCTAssertEqual(RemoteConfig.place(of: ids[0], in: "new_home"), RemoteConfig.place(of: ids[0], in: "new_home"))
    }

    func testSelectedMaintenanceSwitchesOffOnlyTheChosenFeatures() {
        var config = RemoteConfig()
        config.maintenance = .init(active: true, mode: "selected", features: ["shopping_lists"])
        XCTAssertFalse(config.isOn("shopping_lists", for: person()))
        XCTAssertTrue(config.isOn("meal_planner", for: person()))
        XCTAssertNil(config.block(for: person()))
        config.maintenance.active = false
        XCTAssertTrue(config.isOn("shopping_lists", for: person()))
    }

    func testReadsTheServersAnswer() throws {
        let answer = #"""
        {"server_time":"2026-12-24T10:00:00.123456+00:00",
         "maintenance":{"active":true,"mode":"full","message":"Back soon.","starts_at":null,"ends_at":null,"eta":"2026-12-24T12:30:00.5+00:00","features":["gift_offer"],"audience":"all","bypass":["abc"]},
         "flags":{"meal_planner":{"users":"all","enabled":false,"rollout":40,"platforms":["ios"],"min_version":"1.2","subscription":"premium"}},
         "settings":{"app.name":"Bunny Plate","app.min_version":"1.1","app.force_update":true,"app.update_url":null,"app.update_message":"Update please."}}
        """#
        let config = try RemoteConfig.read(Data(answer.utf8))
        XCTAssertEqual(config.maintenance.mode, "full")
        XCTAssertEqual(config.maintenance.eta, ISO8601DateFormatter().date(from: "2026-12-24T12:30:00+00:00"))
        XCTAssertEqual(config.maintenance.bypass, ["abc"])
        XCTAssertEqual(config.flags["meal_planner"], .init(enabled: false, minVersion: "1.2", users: "all", subscription: "premium", platforms: ["ios"], rollout: 40))
        XCTAssertEqual(config.minVersion, "1.1")
        XCTAssertTrue(config.forceUpdate)
        XCTAssertNil(config.updateURL)
        XCTAssertThrowsError(try RemoteConfig.read(Data("[]".utf8)))
        XCTAssertThrowsError(try RemoteConfig.read(Data(#"{"error":"down"}"#.utf8)))
    }

    func testAsksTheServerKeepsTheAnswerAndSurvivesAFailure() async {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let file = folder.appendingPathComponent("config.json")
        let saved = UserDefaults(suiteName: "remote.\(UUID().uuidString)")!
        defer { try? FileManager.default.removeItem(at: folder); ConfigAnswers.body = nil; ConfigAnswers.asked = [] }
        let c = URLSessionConfiguration.ephemeral
        c.protocolClasses = [ConfigAnswers.self]
        let session = URLSession(configuration: c)

        let server = RemoteConfigServer(session: session, file: file, saved: saved, version: "1.0")
        XCTAssertNil(server.block(premium: true), "nothing known yet: the app runs")
        ConfigAnswers.body = #"{"maintenance":{"active":true,"mode":"full","message":"Back soon."},"flags":{},"settings":{}}"#
        let start = Date()
        await server.refresh(now: start)
        XCTAssertEqual(server.block(premium: true), .maintenance(message: "Back soon.", eta: nil, urgent: false))
        XCTAssertEqual(ConfigAnswers.asked.count, 1)
        XCTAssertNil(ConfigAnswers.asked[0].url?.query, "nothing about the person goes in the address")
        XCTAssertEqual(ConfigAnswers.sent, ["{}"], "and nothing in the body")

        await server.refresh(now: start.addingTimeInterval(60))
        XCTAssertEqual(ConfigAnswers.asked.count, 1, "not asked again within five minutes")

        ConfigAnswers.body = nil // the server is down
        await server.refresh(now: start.addingTimeInterval(400))
        XCTAssertNotNil(server.block(premium: true), "the last answer is kept")
        let reopened = RemoteConfigServer(session: session, file: file, saved: saved, version: "1.0")
        XCTAssertNotNil(reopened.block(premium: true), "and it is still there after the app is closed")
        XCTAssertEqual(reopened.installID, server.installID, "the install id is made once")
        XCTAssertEqual(server.installID, server.installID.lowercased())

        ConfigAnswers.body = #"{"maintenance":{"active":false,"mode":"off"},"flags":{},"settings":{}}"#
        await server.refresh(now: start.addingTimeInterval(401))
        XCTAssertNil(server.block(premium: true), "maintenance ends when the server says so")
    }
}

private final class ConfigAnswers: URLProtocol {
    static var body: String?
    static var asked: [URLRequest] = []
    static var sent: [String] = []
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        Self.asked.append(request)
        if let stream = request.httpBodyStream {
            stream.open()
            var data = Data(), buffer = [UInt8](repeating: 0, count: 1024)
            while stream.hasBytesAvailable { let n = stream.read(&buffer, maxLength: buffer.count); if n <= 0 { break }; data.append(buffer, count: n) }
            Self.sent.append(String(decoding: data, as: UTF8.self))
        } else if let data = request.httpBody {
            Self.sent.append(String(decoding: data, as: UTF8.self))
        }
        client?.urlProtocol(self, didReceive: HTTPURLResponse(url: request.url!, statusCode: Self.body == nil ? 500 : 200, httpVersion: nil, headerFields: nil)!, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data((Self.body ?? "").utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}
