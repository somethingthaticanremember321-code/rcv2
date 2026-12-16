import XCTest
@testable import Yuck

final class UsageQuotaServiceTests: XCTestCase {
    func testThreeFreeScansAndRepeatBarcodeStaysFree() {
        let quota = UsageQuotaService(store: InMemoryQuotaBackingStore())
        XCTAssertEqual(quota.remainingFreeScans(isPro: false), 3)

        for i in 1...3 {
            XCTAssertTrue(quota.consumeScanIfNeeded(identifier: "barcode_\(i)", isPro: false))
        }
        XCTAssertEqual(quota.remainingFreeScans(isPro: false), 0)
        // Repeat scan of unlocked barcode remains accessible
        XCTAssertTrue(quota.canPerformScan(identifier: "barcode_1", isPro: false))
        // New 4th barcode requires Pro
        XCTAssertFalse(quota.canPerformScan(identifier: "barcode_4", isPro: false))
        XCTAssertTrue(quota.canPerformScan(identifier: "barcode_4", isPro: true))
    }
}
