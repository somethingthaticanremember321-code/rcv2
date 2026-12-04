import Foundation
import SwiftData

@Model
final class ScanRecord {
    @Attribute(.unique) var id: UUID
    var barcode: String
    var productName: String
    var brand: String
    var categoryBucket: String // Snacks, Drinks, Breakfast, Pantry, Dairy, Skincare, Haircare, Body
    var isCosmetic: Bool
    var score: Int
    var verdictRaw: String
    var roast: String
    var overview: String
    var isFavorite: Bool
    var factsJSON: Data
    var verdictJSON: Data
    var scannedAt: Date

    init(
        id: UUID = UUID(),
        barcode: String,
        productName: String,
        brand: String,
        categoryBucket: String,
        isCosmetic: Bool,
        score: Int,
        verdictRaw: String,
        roast: String,
        overview: String,
        isFavorite: Bool = false,
        facts: ProductFacts,
        verdict: ProductVerdict,
        scannedAt: Date = Date()
    ) {
        self.id = id
        self.barcode = barcode
        self.productName = productName
        self.brand = brand
        self.categoryBucket = categoryBucket
        self.isCosmetic = isCosmetic
        self.score = score
        self.verdictRaw = verdictRaw
        self.roast = roast
        self.overview = overview
        self.isFavorite = isFavorite
        self.factsJSON = (try? JSONEncoder().encode(facts)) ?? Data()
        self.verdictJSON = (try? JSONEncoder().encode(verdict)) ?? Data()
        self.scannedAt = scannedAt
    }

    var decodedFacts: ProductFacts? {
        try? JSONDecoder().decode(ProductFacts.self, from: factsJSON)
    }

    var decodedVerdict: ProductVerdict? {
        try? JSONDecoder().decode(ProductVerdict.self, from: verdictJSON)
    }
}

@Model
final class UpgradeChecklistItem {
    @Attribute(.unique) var id: UUID
    var poorScanId: UUID
    var poorProductName: String
    var poorBrand: String
    var poorScore: Int
    var cleanSwapName: String
    var cleanSwapBrand: String
    var cleanSwapScore: Int
    var swapReason: String
    var categoryBucket: String
    var isCompleted: Bool
    var createdAt: Date
    var completedAt: Date?

    init(
        id: UUID = UUID(),
        poorScanId: UUID,
        poorProductName: String,
        poorBrand: String,
        poorScore: Int,
        cleanSwapName: String,
        cleanSwapBrand: String,
        cleanSwapScore: Int,
        swapReason: String,
        categoryBucket: String,
        isCompleted: Bool = false,
        createdAt: Date = Date(),
        completedAt: Date? = nil
    ) {
        self.id = id
        self.poorScanId = poorScanId
        self.poorProductName = poorProductName
        self.poorBrand = poorBrand
        self.poorScore = poorScore
        self.cleanSwapName = cleanSwapName
        self.cleanSwapBrand = cleanSwapBrand
        self.cleanSwapScore = cleanSwapScore
        self.swapReason = swapReason
        self.categoryBucket = categoryBucket
        self.isCompleted = isCompleted
        self.createdAt = createdAt
        self.completedAt = completedAt
    }

    var scoreDelta: Int {
        cleanSwapScore - poorScore
    }
}

@Model
final class ShoppingListItem {
    @Attribute(.unique) var id: UUID
    var name: String
    var brand: String
    var expectedScore: Int
    var categoryBucket: String
    var isPurchased: Bool
    var addedAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        brand: String,
        expectedScore: Int,
        categoryBucket: String,
        isPurchased: Bool = false,
        addedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.brand = brand
        self.expectedScore = expectedScore
        self.categoryBucket = categoryBucket
        self.isPurchased = isPurchased
        self.addedAt = addedAt
    }
}

@Model
final class ChatMessageRecord {
    @Attribute(.unique) var id: UUID
    var role: String // "user" or "assistant"
    var content: String
    var suggestedSwapName: String?
    var suggestedSwapBrand: String?
    var suggestedSwapScore: Int?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        role: String,
        content: String,
        suggestedSwapName: String? = nil,
        suggestedSwapBrand: String? = nil,
        suggestedSwapScore: Int? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.role = role
        self.content = content
        self.suggestedSwapName = suggestedSwapName
        self.suggestedSwapBrand = suggestedSwapBrand
        self.suggestedSwapScore = suggestedSwapScore
        self.createdAt = createdAt
    }
}
