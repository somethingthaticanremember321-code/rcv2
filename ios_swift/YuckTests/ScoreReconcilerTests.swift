import XCTest
@testable import Yuck

final class ScoreReconcilerTests: XCTestCase {
    func testFillsOverviewAndStripsContradictoryPraiseOnLowScore() {
        let facts = DemoProducts.demoPoorSnackFacts
        let raw = ProductVerdict(score: 22, verdict: .bad, overview: "This is an excellent choice overall for health.")
        let fixed = ScoreReconciler.reconcile(verdict: raw, facts: facts)
        XCTAssertFalse(fixed.overview.lowercased().contains("excellent choice overall"))
        XCTAssertFalse((fixed.roast ?? "").isEmpty)
    }
}
