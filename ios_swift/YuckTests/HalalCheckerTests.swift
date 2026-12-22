import XCTest
@testable import Yuck

final class HalalCheckerTests: XCTestCase {
    private func check(_ ingredients: String, category: ProductCategory = .food) -> HalalChecker.Result {
        HalalChecker.evaluate(ProductFacts(name: "Test product", category: category, ingredientsText: ingredients))
    }

    func testFlagsPorkInEachLanguage() {
        for text in ["Pork fat, salt", "domuz yağı", "دهن خنزير", "varkensvlees", "fläskkött", "wieprzowina", "χοιρινό", "돼지고기", "豚肉", "lemak babi", "свинина", "viande de porc"] {
            XCTAssertFalse(check(text).avoid.isEmpty, text)
        }
    }

    func testAsksToCheckGelatinCarmineAndE471() {
        for text in ["Sugar, gelatin", "jelatin", "جيلاتين", "żelatyna", "желатин", "젤라틴", "ゼラチン", "gélatine", "colour E120", "emulsifier E 471"] {
            let result = check(text)
            XCTAssertFalse(result.check.isEmpty, text)
            XCTAssertTrue(result.avoid.isEmpty, text)
        }
    }

    func testIgnoresLookalikes() {
        for text in ["Champignons, graham flour, sugar", "Rice, water, salt", "White wine vinegar", "Fish gelatin", "Pork-free seasoning"] {
            XCTAssertTrue(check(text).isEmpty, text)
        }
    }

    func testFattyAlcoholInSkincareIsNotFlagged() {
        XCTAssertTrue(check("Aqua, Cetyl Alcohol, Glycerin", category: .cosmetic).isEmpty)
    }

    func testRowsAppearOnlyForHalalProfile() {
        let facts = ProductFacts(name: "Gummies", ingredientsText: "Sugar, gelatin, colour E120")
        var profile = UserProfile.default
        profile.diet = .none
        XCTAssertFalse(ScoringEngine.scoreProduct(facts, profile: profile).negatives.contains { $0.id == "halal_check" })
        profile.diet = .halal
        XCTAssertTrue(ScoringEngine.scoreProduct(facts, profile: profile).negatives.contains { $0.id == "halal_check" })
    }
}
