import XCTest
@testable import EatSmart

@MainActor
final class FoodsTests: XCTestCase {
    private func store() -> AppStore {
        let s = AppStore(storage: DefaultsBox(UserDefaults(suiteName: "foods-" + UUID().uuidString)!))
        s.profile.equipment = Set(Equipment.allCases)
        s.generatePlan()
        return s
    }

    /// Same name, unit, aisle and price as in the recipes, or the list would show the food twice.
    func testFoodsMatchRecipeIngredients() {
        XCTAssertEqual(Set(Foods.list.map(\.name)).count, Foods.list.count)
        for i in SampleData.builtIn.flatMap(\.ingredients) {
            guard let f = Foods.named(i.name) else { continue }
            XCTAssertEqual(f.unit, i.unit, i.name); XCTAssertEqual(f.aisle, i.aisle, i.name); XCTAssertEqual(f.unitPrice, i.unitPrice, i.name)
        }
        for f in Foods.list { XCTAssertTrue((0...35).contains(f.protein) && f.price > 0 && f.price < 15, f.name) }
        XCTAssertEqual(Foods.named("Eggs")!.packProtein, 75.6, accuracy: 0.1)
    }

    func testAddedFoodJoinsTheList() throws {
        let s = store(), rice = try XCTUnwrap(Foods.named("Rice")), r = try XCTUnwrap(SampleData.recipe("chicken-rice"))
        s.choose(r, servings: 2)
        let before = try XCTUnwrap(s.shopping.first { $0.name == "Rice" }).qty
        s.setPacks(rice, 2)
        let rows = s.shopping.filter { $0.name == "Rice" }
        XCTAssertEqual(rows.count, 1); XCTAssertEqual(rows[0].qty, before + 1800); XCTAssertTrue(rows[0].own)
        s.choose(r, servings: 0)
        XCTAssertFalse(s.listIsEmpty)
        s.setPacks(rice, 0)
        XCTAssertTrue(s.listIsEmpty); XCTAssertTrue(s.shopping.isEmpty)
    }

    func testBoughtFoodLeavesTheListAndSuggestsRecipes() throws {
        let s = store(), chicken = try XCTUnwrap(Foods.named("Chicken breast"))
        s.setPacks(chicken, 1)
        s.bought([.init(food: chicken, packs: 1)])
        XCTAssertTrue(s.shopping.isEmpty); XCTAssertTrue(s.extras.isEmpty); XCTAssertTrue(s.listIsEmpty)
        s.setPacks(chicken, 2)
        XCTAssertEqual(s.shopping.first?.qty, 900, "added on purpose, so it shows although there is some at home")
        s.bought([.init(food: chicken, packs: 1)])
        XCTAssertEqual(s.pantry.count, 1); XCTAssertEqual(s.pantry[0].qty, 900)
        let found = s.recipes(using: ["Chicken breast", "Rice"])
        XCTAssertTrue(found.contains { $0.recipe.id == "chicken-rice" && !$0.missing.contains("Rice") })
        XCTAssertEqual(found.map(\.missing.count), found.map(\.missing.count).sorted())
        XCTAssertTrue(s.recipes(using: []).isEmpty)
    }

    func testAllergyRemovesAddedFood() throws {
        let s = store()
        s.setPacks(try XCTUnwrap(Foods.named("Greek yogurt")), 1)
        s.profile.allergies = [.dairy]
        XCTAssertFalse(s.suits(Foods.named("Milk")!))
        s.applyProfileChanges()
        XCTAssertTrue(s.extras.isEmpty)
    }

    func testReceiptLines() {
        let lines: [(String, String?)] = [
            ("CHKN BRST BNLS 2.31 LB", "Chicken breast"), ("GV LRG EGGS 12CT", "Eggs"), ("GREEK YOGURT PLN 32OZ  5.48", "Greek yogurt"), ("SOY MILK UNSWT", "Soy milk"),
            ("PEANUT BUTTER CRMY", "Peanut butter"), ("ORG FIRM TOFU", "Firm tofu"), ("2% MILK 1/2 GAL", "Milk"), ("BANANAS 1.12 lb @ 0.59", "Bananas"), ("SWT POTATOES", "Sweet potatoes"),
            ("REESES PEANUT BUTTER CUPS", nil), ("ALMOND MILK", nil), ("MILK CHOCOLATE BAR", nil), ("CHICKEN NOODLE SOUP", nil), ("EGGPLANT", nil), ("BANANA BREAD", nil),
            ("APPLE JUICE", nil), ("TUNA CAT FOOD", nil), ("SUBTOTAL 23.10", nil), ("THANK YOU", nil), ("", nil)]
        for (line, want) in lines { XCTAssertEqual(Receipt.food(in: line)?.name, want, line) }
        XCTAssertEqual(Receipt.foods(in: ["EGGS", "TOFU", "EGGS"]).map(\.packs), [2, 1])
    }

    /// Draws a receipt and reads it the way a photo is read.
    func testReadsAReceiptPicture() async throws {
        let text = ["FRESH MARKET", "CHKN BRST BNLS        8.42", "LRG EGGS 12CT         3.49", "GREEK YOGURT PLAIN    5.48", "RED LENTILS 1LB       1.89", "PAPER TOWELS          6.99", "TOTAL                26.27"]
        let image = UIGraphicsImageRenderer(size: CGSize(width: 700, height: 620)).image { c in
            UIColor.white.setFill(); c.fill(CGRect(x: 0, y: 0, width: 700, height: 620))
            for (n, line) in text.enumerated() {
                (line as NSString).draw(at: CGPoint(x: 40, y: 40 + n * 76), withAttributes: [.font: UIFont.monospacedSystemFont(ofSize: 34, weight: .regular), .foregroundColor: UIColor.black])
            }
        }
        let lines = try await ReceiptReader.lines(in: try XCTUnwrap(image.jpegData(compressionQuality: 0.8)))
        XCTAssertEqual(Receipt.foods(in: lines).map(\.food.name), ["Chicken breast", "Eggs", "Greek yogurt", "Red lentils"], "\(lines)")
    }

    /// The drafts waiting for approval are ones the app can show, with an animation for every step.
    func testRecipeDrafts() throws {
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("RecipeDrafts/high-protein.json")
        guard let data = try? Data(contentsOf: file) else { throw XCTSkip("no drafts") }
        let c = try RecipeCatalog.read(data, after: RecipeCatalog())
        XCTAssertTrue(c.hidden.isEmpty, "\(c.hidden)")
        let own = Set(SampleData.builtIn.map(\.id))
        for r in c.recipes {
            XCTAssertFalse(own.contains(r.id), r.id)
            XCTAssertTrue(r.steps.allSatisfy { $0.action != nil }, r.id)
            XCTAssertEqual(Double(r.protein * 4 + r.carbs * 4 + r.fat * 9), Double(r.kcal), accuracy: Double(r.kcal) * 0.06, r.id)
            for i in r.ingredients { if let f = Foods.named(i.name) {
                XCTAssertTrue(f.unit == i.unit && f.unitPrice == i.unitPrice, "\(r.id) \(i.name)")
                XCTAssertTrue(Set(f.allergens).isSubset(of: r.allergens) && Set(r.diets).isSubset(of: f.diets), "\(r.id) \(i.name)")
            } }
        }
        for f in Foods.list { for r in SampleData.builtIn where r.ingredients.contains(where: { $0.name == f.name }) {
            XCTAssertTrue(Set(f.allergens).isSubset(of: r.allergens) && Set(r.diets).isSubset(of: f.diets), "\(r.id) \(f.name)")
        } }
    }
}
