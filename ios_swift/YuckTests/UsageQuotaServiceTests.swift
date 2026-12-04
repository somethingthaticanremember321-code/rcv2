import XCTest
@testable import Yuck

final class UsageQuotaServiceTests: XCTestCase {
    func testFiveFreeScansAndRepeatBarcodeStaysFree() {
        let quota = UsageQuotaService(store: InMemoryQuotaBackingStore())
        XCTAssertEqual(quota.remainingFreeScans(isPro: false), 5)

        for i in 1...5 {
            XCTAssertTrue(quota.consumeScanIfNeeded(identifier: "barcode_\(i)", isPro: false))
        }
        XCTAssertEqual(quota.remainingFreeScans(isPro: false), 0)
        // Repeat scan of unlocked barcode remains accessible
        XCTAssertTrue(quota.canPerformScan(identifier: "barcode_1", isPro: false))
        // New 6th barcode requires Pro
        XCTAssertFalse(quota.canPerformScan(identifier: "barcode_6", isPro: false))
        XCTAssertTrue(quota.canPerformScan(identifier: "barcode_6", isPro: true))
    }
}
