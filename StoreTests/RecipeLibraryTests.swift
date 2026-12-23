import XCTest
@testable import EatSmart

@MainActor
final class RecipeLibraryTests: XCTestCase {
    private var folder: URL!
    private var file: URL { folder.appendingPathComponent("Recipes/catalog.json") }

    override func setUp() async throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        SampleData.use(RecipeCatalog())
    }

    override func tearDown() async throws {
        SampleData.use(RecipeCatalog())
        FakeServer.answer = nil
        FakeServer.requests = []
        try? FileManager.default.removeItem(at: folder)
    }

    /// A row as the server sends it, with extra columns the app doesn't use.
    private func row(_ id: String, _ change: [String: Any] = [:]) -> [String: Any] {
        var r: [String: Any] = [
            "id": id, "title": "Pea Soup", "blurb": "Green and quick.", "emoji": "🥣", "meal": "dinner", "servings": 2, "prep": 5, "cook": 15,
            "difficulty": "beginner", "kcal": 400, "protein": 25, "carbs": 50, "fat": 9, "fiber": 12,
            "ingredients": [["name": "Peas", "qty": 300, "unit": "g", "aisle": "produce", "unitPrice": 0.004]],
            "steps": [["text": "Simmer the peas.", "seconds": 600, "action": "simmer"], ["text": "Serve.", "seconds": NSNull(), "action": NSNull()]],
            "storage": "Fridge: 3 days.", "reheat": "Until steaming.", "allergens": [], "diets": ["omnivore", "vegan"], "needs": ["stove"],
            "published": true, "sort_order": 10, "updated_at": "2026-12-23T00:00:00+00:00"]
        r.merge(change) { $1 }
        return r
    }
    private func read(_ rows: [[String: Any]], after old: RecipeCatalog = RecipeCatalog()) throws -> RecipeCatalog {
        try RecipeCatalog.read(JSONSerialization.data(withJSONObject: rows), after: old)
    }

    func testBuiltInRecipesPassTheSameChecks() {
        for r in SampleData.builtIn { XCTAssertTrue(r.isSound, r.id) }
    }

    func testAddsAndCorrects() throws {
        SampleData.use(try read([row("pea-soup"), row("protein-oats", ["title": "Better Oats", "meal": "breakfast"])]))
        XCTAssertEqual(SampleData.recipes.count, SampleData.builtIn.count + 1)
        XCTAssertEqual(SampleData.recipe("pea-soup")?.steps.first?.action, .simmer)
        XCTAssertEqual(SampleData.recipes.first?.title, "Better Oats")
    }

    func testStepWithoutAnimationKeepsTheBuiltInOne() throws {
        let mine = try XCTUnwrap(SampleData.builtIn.first), step = mine.steps[0]
        SampleData.use(try read([row(mine.id, ["steps": [["text": step.text], ["text": "Something new."]]])]))
        let steps = try XCTUnwrap(SampleData.recipe(mine.id)).steps
        XCTAssertNotNil(step.action)
        XCTAssertEqual(steps.map(\.action), [step.action, nil])
    }

    func testUnknownAnimationStillLoads() throws {
        let c = try read([row("pea-soup", ["steps": [["text": "Juggle.", "action": "not-drawn-yet"]]])])
        XCTAssertEqual(c.recipes.count, 1)
        XCTAssertNil(c.recipes[0].steps[0].action)
    }

    func testUnreadableAllergenHidesTheRecipeInsteadOfShowingTheOldOne() throws {
        SampleData.use(try read([row("pea-soup"), row("protein-oats", ["allergens": ["sesame"]])]))
        XCTAssertFalse(SampleData.recipes.contains { $0.id == "protein-oats" })
        XCTAssertNotNil(SampleData.recipe("protein-oats"), "a day already planned must still show its meal")
    }

    func testBrokenRowsAreLeftOut() throws {
        var noAllergens = row("no-allergens"); noAllergens["allergens"] = nil
        let c = try read([row("pea-soup"), row("pea-soup"), row("zero", ["servings": 0]), row("no-kcal", ["kcal": 0]), row("empty", ["ingredients": []]), noAllergens])
        XCTAssertEqual(c.recipes.map(\.id), ["pea-soup"])
        XCTAssertEqual(c.hidden, ["zero", "no-kcal", "empty", "no-allergens"])
    }

    func testUselessAnswersAreRefused() {
        XCTAssertThrowsError(try read([row("zero", ["servings": 0])]))
        XCTAssertThrowsError(try RecipeCatalog.read(Data("{\"error\":\"x\"}".utf8), after: RecipeCatalog()))
        XCTAssertThrowsError(try RecipeCatalog.read(Data("<html>".utf8), after: RecipeCatalog()))
    }

    func testWithdrawnRecipeIsNoLongerOfferedButStillFound() throws {
        let first = try read([row("pea-soup"), row("other")])
        SampleData.use(try read([row("other")], after: first))
        XCTAssertFalse(SampleData.recipes.contains { $0.id == "pea-soup" })
        XCTAssertEqual(SampleData.recipe("pea-soup")?.title, "Pea Soup")
    }

    func testCorrectedAllergenSwapsMealsStillToCome() throws {
        let store = AppStore(storage: DefaultsBox(UserDefaults(suiteName: "recipes-" + UUID().uuidString)!))
        store.profile.allergies = [.fish]
        XCTAssertTrue(store.generatePlan())
        let meal = try XCTUnwrap(store.plan.first?.meals.first)
        let old = try XCTUnwrap(SampleData.recipe(meal.recipeID))
        store.choose(old, servings: 2)
        let ticked = try XCTUnwrap(store.plan.first?.meals.last { $0.recipeID != old.id })

        var fixed = old
        fixed.allergens.append(.fish)
        store.useRecipes(RecipeCatalog(recipes: [fixed]))

        let meals = store.plan.flatMap(\.meals)
        XCTAssertFalse(meals.contains { $0.recipeID == old.id })
        XCTAssertFalse(store.isChosen(old.id))
        XCTAssertTrue(meals.contains(ticked), "other meals stay as they were")
        for m in meals { XCTAssertTrue(store.eligible.contains { $0.id == m.recipeID }) }
        XCTAssertEqual(store.plan.first?.meals.first?.meal, meal.meal)
    }

    func testNewRecipesLeaveThePlanAlone() throws {
        let store = AppStore(storage: DefaultsBox(UserDefaults(suiteName: "recipes-" + UUID().uuidString)!))
        store.generatePlan()
        let plan = store.plan
        store.useRecipes(try read([row("pea-soup")]))
        XCTAssertEqual(store.plan, plan)
        XCTAssertTrue(store.eligible.contains { $0.id == "pea-soup" })
    }

    // MARK: Downloading

    private func server(key: String = "public") -> RecipeServer {
        let c = URLSessionConfiguration.ephemeral
        c.protocolClasses = [FakeServer.self]
        return RecipeServer(key: key, session: URLSession(configuration: c), file: file)
    }

    func testDownloadsKeepsACopyAndSendsNothingPersonal() async throws {
        FakeServer.answer = (200, try JSONSerialization.data(withJSONObject: [row("pea-soup")]))
        let one = server()
        let got = await one.refresh()
        XCTAssertEqual(got?.recipes.map(\.id), ["pea-soup"])
        let again = await one.refresh()
        XCTAssertNil(again)
        XCTAssertEqual(FakeServer.requests.count, 1, "at most once an hour")
        let request = try XCTUnwrap(FakeServer.requests.first)
        XCTAssertEqual(request.httpMethod, "GET")
        XCTAssertNil(request.httpBody)
        XCTAssertEqual(request.url, RecipeServer.address)
        XCTAssertEqual(server().catalog, got, "still there offline")
    }

    func testFailuresKeepTheCopyAndTryAgain() async throws {
        FakeServer.answer = (200, try JSONSerialization.data(withJSONObject: [row("pea-soup")]))
        _ = await server().refresh()
        let later = server()
        for bad in [(500, Data("[]".utf8)), (401, Data("{}".utf8)), (200, Data("<html>".utf8)), nil] as [(Int, Data)?] {
            FakeServer.answer = bad
            let got = await later.refresh()
            XCTAssertNil(got)
        }
        XCTAssertEqual(FakeServer.requests.count, 5)
        XCTAssertEqual(server().catalog.recipes.map(\.id), ["pea-soup"])
    }

    func testStaysQuietWithoutAKey() async {
        let got = await server(key: "").refresh()
        XCTAssertNil(got)
        XCTAssertTrue(FakeServer.requests.isEmpty)
    }
}

/// Answers instead of the real server. No answer means no connection.
private final class FakeServer: URLProtocol {
    static var answer: (Int, Data)?
    static var requests: [URLRequest] = []
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        Self.requests.append(request)
        guard let (code, data) = Self.answer else { client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet)); return }
        client?.urlProtocol(self, didReceive: HTTPURLResponse(url: request.url!, statusCode: code, httpVersion: nil, headerFields: nil)!, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}
