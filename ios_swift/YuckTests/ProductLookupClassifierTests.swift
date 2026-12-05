import XCTest
@testable import Yuck

final class ProductLookupClassifierTests: XCTestCase {
    func testCosmeticOverridesFoodKeywordsInOatMilkCleanser() {
        XCTAssertTrue(ProductLookupService.isLikelyCosmetic("Oat Milk Gentle Face Cleanser"))
        XCTAssertFalse(ProductLookupService.isLikelyFood("Oat Milk Gentle Face Cleanser"))
    }

    func testRejectsBarcodeDirectoryGarbageTitles() {
        XCTAssertFalse(ProductLookupService.isValidProductName("Find ISBN 123456", barcode: "123456"))
        XCTAssertFalse(ProductLookupService.isValidProductName("Unknown"))
        XCTAssertTrue(ProductLookupService.isValidProductName("Siete Sea Salt Tortilla Chips", barcode: "0850004201122"))
    }

    func testCosmeticBrandsAreDetectedProperly() {
        XCTAssertTrue(ProductLookupService.isLikelyCosmetic("CeraVe Foaming Facial Cleanser"))
        XCTAssertTrue(ProductLookupService.isLikelyCosmetic("La Roche-Posay Toleriane Double Repair"))
        XCTAssertFalse(ProductLookupService.isLikelyCosmetic("Siete Sea Salt Tortilla Chips"))
    }
}
