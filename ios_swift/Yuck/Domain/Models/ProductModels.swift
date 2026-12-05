import Foundation

enum ProductCategory: String, Codable, Sendable, CaseIterable {
    case food
    case beverage
    case cosmetic
    case other
}

enum FactSource: String, Codable, Sendable {
    case database
    case label
    case aiEstimate
    case derived
}

enum RiskLevel: Int, Codable, Sendable, Comparable {
    case none = 0
    case limited = 1
    case moderate = 2
    case high = 3

    static func < (lhs: RiskLevel, rhs: RiskLevel) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

enum SkinConcern: String, Codable, Sendable {
    case irritant
    case pores
    case fragrance
    case hormones
    case helper
}

enum Verdict: String, Codable, Sendable {
    case excellent
    case good
    case poor
    case bad

    var localizedKey: String {
        switch self {
        case .excellent: return "verdict_excellent"
        case .good:      return "verdict_good"
        case .poor:      return "verdict_poor"
        case .bad:       return "verdict_bad"
        }
    }

    var artworkName: String {
        switch self {
        case .excellent: return "art_verdict_excellent"
        case .good:      return "art_verdict_good"
        case .poor:      return "art_verdict_poor"
        case .bad:       return "art_verdict_bad"
        }
    }
}

enum FactLevel: Int, Codable, Sendable, Comparable {
    case good = 0
    case moderate = 1
    case bad = 2

    static func < (lhs: FactLevel, rhs: FactLevel) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

struct NutritionPer100: Codable, Sendable, Equatable {
    var kcal: Double?
    var carbsG: Double?
    var sugarG: Double?
    var fatG: Double?
    var satFatG: Double?
    var saltG: Double?
    var fiberG: Double?
    var proteinG: Double?
}

struct AdditiveFact: Codable, Sendable, Identifiable, Equatable {
    var id: String { "\(code)-\(name)" }
    let code: String
    let name: String
    let risk: RiskLevel
    var explanation: String? = nil
}

struct CosmeticIngredientFact: Codable, Sendable, Identifiable, Equatable {
    var id: String { name.lowercased() }
    let name: String
    let risk: RiskLevel
    let concerns: Set<SkinConcern>
    var explanation: String? = nil
}

struct ProductFacts: Codable, Sendable, Equatable {
    var barcode: String?
    var name: String
    var brand: String
    var category: ProductCategory
    var nutrition: NutritionPer100?
    var servingSizeG: Double?
    var ingredientsText: String
    var additives: [AdditiveFact]
    var cosmeticIngredients: [CosmeticIngredientFact]
    var novaGroup: Int?
    var isOrganic: Bool
    var isVegan: Bool?
    var isGlutenFree: Bool?
    var isDataIncomplete: Bool
    var imageURL: String? = nil
    var sources: [String: FactSource]

    init(
        barcode: String? = nil,
        name: String,
        brand: String = "",
        category: ProductCategory = .food,
        nutrition: NutritionPer100? = nil,
        servingSizeG: Double? = nil,
        ingredientsText: String = "",
        additives: [AdditiveFact] = [],
        cosmeticIngredients: [CosmeticIngredientFact] = [],
        novaGroup: Int? = nil,
        isOrganic: Bool = false,
        isVegan: Bool? = nil,
        isGlutenFree: Bool? = nil,
        isDataIncomplete: Bool = false,
        imageURL: String? = nil,
        sources: [String: FactSource] = [:]
    ) {
        self.barcode = barcode
        self.name = name
        self.brand = brand
        self.category = category
        self.nutrition = nutrition
        self.servingSizeG = servingSizeG
        self.ingredientsText = ingredientsText
        self.additives = additives
        self.cosmeticIngredients = cosmeticIngredients
        self.novaGroup = novaGroup
        self.isOrganic = isOrganic
        self.isVegan = isVegan
        self.isGlutenFree = isGlutenFree
        self.isDataIncomplete = isDataIncomplete
        self.imageURL = imageURL
        self.sources = sources
    }
}

struct FactRowData: Codable, Sendable, Identifiable, Equatable {
    let id: String
    let labelKey: String
    let descKey: String
    let valueText: String
    let level: FactLevel
    var scalePosition: Double? = nil
    var value: Double? = nil
    var detailItems: [String] = []
}

struct Alternative: Codable, Sendable, Identifiable, Equatable {
    var id: String { "\(brand)-\(name)" }
    let name: String
    let brand: String
    let score: Int
    let verdict: Verdict
    var reasonKey: String? = nil
    var reason: String? = nil
    var cleanHighlights: [String] = []
    var barcode: String? = nil
    var imageURL: String? = nil
}

struct ScoreBreakdown: Codable, Sendable, Equatable {
    let nutrition: Double
    let additives: Double
    let processing: Double
    var cappedAt: Int? = nil
    var capReasonKey: String? = nil
    var nutritionBadPoints: [String: Double] = [:]
    var nutritionGoodPoints: [String: Double] = [:]
}

struct BodyEffect: Codable, Sendable, Identifiable, Equatable {
    var id: String { key }
    let key: String
    let level: FactLevel
    let iconName: String
}

struct ProductVerdict: Codable, Sendable, Equatable {
    let score: Int
    let verdict: Verdict
    let negatives: [FactRowData]
    let positives: [FactRowData]
    var overview: String
    var roast: String?
    var alternatives: [Alternative]
    var hasEstimates: Bool
    var cappedBy: Int?
    var servingSizeText: String?
    var isCosmetic: Bool
    var breakdown: ScoreBreakdown?
    var keyTakeaways: [String]
    var triggeredBlacklistMatches: [String]
    var bodyEffects: [BodyEffect]

    init(
        score: Int,
        verdict: Verdict,
        negatives: [FactRowData] = [],
        positives: [FactRowData] = [],
        overview: String = "",
        roast: String? = nil,
        alternatives: [Alternative] = [],
        hasEstimates: Bool = false,
        cappedBy: Int? = nil,
        servingSizeText: String? = nil,
        isCosmetic: Bool = false,
        breakdown: ScoreBreakdown? = nil,
        keyTakeaways: [String] = [],
        triggeredBlacklistMatches: [String] = [],
        bodyEffects: [BodyEffect] = []
    ) {
        self.score = score
        self.verdict = verdict
        self.negatives = negatives
        self.positives = positives
        self.overview = overview
        self.roast = roast
        self.alternatives = alternatives
        self.hasEstimates = hasEstimates
        self.cappedBy = cappedBy
        self.servingSizeText = servingSizeText
        self.isCosmetic = isCosmetic
        self.breakdown = breakdown
        self.keyTakeaways = keyTakeaways
        self.triggeredBlacklistMatches = triggeredBlacklistMatches
        self.bodyEffects = bodyEffects
    }
}
