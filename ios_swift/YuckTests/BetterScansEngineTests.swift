import XCTest
@testable import Yuck

final class BetterScansEngineTests: XCTestCase {
    func testBuildsUpgradeForPoorScanOnly() {
        let poorItem = BetterScansEngine.buildSuggestedUpgrade(
            poorScanId: UUID(),
            productName: "Nacho Cheese Tortilla Chips",
            brand: "Brand",
            score: 24,
            categoryBucket: "Snacks",
            isCosmetic: false,
            alternatives: []
        )
        XCTAssertNotNil(poorItem)
        XCTAssertGreaterThanOrEqual(poorItem!.cleanSwapScore, 80)

        let cleanItem = BetterScansEngine.buildSuggestedUpgrade(
            poorScanId: UUID(),
            productName: "Siete Tortilla Chips",
            brand: "Siete",
            score: 90,
            categoryBucket: "Snacks",
            isCosmetic: false,
            alternatives: []
        )
        XCTAssertNil(cleanItem)
    }

    func testCategoryLaddersRankBestScanFirstWithPointDeltas() {
        let now = Date()
        let snaps = [
            ScanSnapshot(id: UUID(), barcode: "1", productName: "Doritos Nacho", brand: "Frito", categoryBucket: "Snacks", isCosmetic: false, score: 22, scannedAt: now),
            ScanSnapshot(id: UUID(), barcode: "2", productName: "Siete Sea Salt", brand: "Siete", categoryBucket: "Snacks", isCosmetic: false, score: 90, scannedAt: now),
            ScanSnapshot(id: UUID(), barcode: "3", productName: "Baked Pita", brand: "Pita", categoryBucket: "Snacks", isCosmetic: false, score: 62, scannedAt: now),
        ]
        let ladders = BetterScansEngine.buildCategoryLadders(from: snaps)
        XCTAssertEqual(ladders.count, 1)
        XCTAssertEqual(ladders[0].bestScan.productName, "Siete Sea Salt")
        XCTAssertEqual(ladders[0].rankedEntries.map(\.pointsBehindBest), [0, 28, 68])
    }

    func testPantryGradeRewardsCompletedUpgrades() {
        let snaps = [
            ScanSnapshot(id: UUID(), barcode: "1", productName: "A", brand: "B", categoryBucket: "Snacks", isCosmetic: false, score: 78, scannedAt: Date())
        ]
        let before = BetterScansEngine.computePantryGrade(scans: snaps, completedUpgrades: 0, pendingUpgrades: 1, pointsGained: 0)
        let after = BetterScansEngine.computePantryGrade(scans: snaps, completedUpgrades: 3, pendingUpgrades: 0, pointsGained: 120)
        XCTAssertGreaterThan(after.averageScore, before.averageScore)
    }
}
