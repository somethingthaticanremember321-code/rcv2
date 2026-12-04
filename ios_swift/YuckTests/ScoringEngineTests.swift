import XCTest
@testable import Yuck

final class ScoringEngineTests: XCTestCase {
    func testPureWaterScores100() {
        let water = ProductFacts(
            name: "Spring Water",
            category: .beverage,
            nutrition: NutritionPer100(kcal: 0, sugarG: 0),
            additives: []
        )
        let verdict = ScoringEngine.scoreFood(water)
        XCTAssertEqual(verdict.score, 100)
        XCTAssertEqual(verdict.verdict, .excellent)
        XCTAssertTrue(verdict.negatives.isEmpty)
    }

    func testHighRiskAdditiveCapsAt49() {
        let chips = DemoProducts.demoPoorSnackFacts
        let verdict = ScoringEngine.scoreFood(chips)
        XCTAssertLessThanOrEqual(verdict.score, 44)
        XCTAssertTrue([.poor, .bad].contains(verdict.verdict))
    }

    func testPersonalBlacklistCapsScoreAt29AndFlagsRow() {
        var profile = UserProfile.default
        profile.personalBlacklist = ["Red 40"]
        let verdict = ScoringEngine.scoreProduct(DemoProducts.demoPoorSnackFacts, profile: profile)
        XCTAssertLessThanOrEqual(verdict.score, 29)
        XCTAssertFalse(verdict.triggeredBlacklistMatches.isEmpty)
        XCTAssertEqual(verdict.negatives.first?.id, "personal_blacklist")
    }

    func testCleanCosmeticWithHelpersScoresAbove85() {
        let verdict = ScoringEngine.scoreCosmetic(DemoProducts.demoCosmeticFacts, skinType: "Dry / Dehydrated")
        XCTAssertGreaterThanOrEqual(verdict.score, 85)
        XCTAssertEqual(verdict.verdict, .excellent)
    }

    func testParabenCosmeticDropsIntoBadTier() {
        let nasty = ProductFacts(
            name: "Heavy Perfume Lotion",
            category: .cosmetic,
            cosmeticIngredients: CosmeticDatabase.extractIngredients(from: "Aqua, Propylparaben, Methylisothiazolinone, Parfum")
        )
        let verdict = ScoringEngine.scoreCosmetic(nasty, skinType: "Sensitive / Reactive")
        XCTAssertLessThanOrEqual(verdict.score, 24)
        XCTAssertEqual(verdict.verdict, .bad)
    }
}
