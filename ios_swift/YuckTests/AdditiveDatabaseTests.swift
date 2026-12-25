import XCTest
@testable import Yuck

final class AdditiveDatabaseTests: XCTestCase {
    func testEachECodeCountsOnce() {
        let found = AdditiveDatabase.extractAdditives(from: "Sugar, citric acid (E330), colour E120, emulsifier E471")
        XCTAssertEqual(found.map(\.code), ["E330", "E120", "E471"])
    }

    func testSpellingsOfOneCodeCountOnce() {
        let found = AdditiveDatabase.extractAdditives(from: "acidity regulator E 330, e-330, E330")
        XCTAssertEqual(found.map(\.code), ["E330"])
    }

    func testNamedAdditivesWithoutECodesAreStillFound() {
        let found = AdditiveDatabase.extractAdditives(from: "Sugar, soy lecithin, sodium benzoate, salt")
        XCTAssertEqual(found.map(\.name), ["soy lecithin", "sodium benzoate"])
    }
}
