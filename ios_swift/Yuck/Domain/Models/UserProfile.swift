import Foundation

enum HealthGoal: String, Codable, CaseIterable, Sendable, Identifiable {
    case cleanEating = "Clean Eating"
    case radiantSkin = "Radiant Skin"
    case gutBalance = "Gut Balance"
    case familySafety = "Family Safety"
    case sugarControl = "Sugar Control"
    case seedOilFree = "Seed-Oil Free"

    var id: String { rawValue }
    var artwork: String {
        switch self {
        case .cleanEating, .sugarControl: return "art_goal_clean_eat"
        case .radiantSkin:                return "art_goal_radiant_skin"
        case .gutBalance, .seedOilFree:   return "art_goal_gut_balance"
        case .familySafety:               return "art_goal_family_safe"
        }
    }
}

enum DietFramework: String, Codable, CaseIterable, Sendable, Identifiable {
    case wholeFood = "Whole Food"
    case plantBased = "Plant-Based"
    case lowSugar = "Low-Sugar / Keto"
    case glutenFree = "Gluten-Free"
    case halal = "Halal"
    case none = "No Strict Diet"

    var id: String { rawValue }
    var artwork: String {
        switch self {
        case .wholeFood, .halal, .none: return "art_diet_wholefood"
        case .plantBased:               return "art_diet_plantbased"
        case .lowSugar:                 return "art_diet_lowsugar"
        case .glutenFree:               return "art_diet_glutenfree"
        }
    }
}

enum SkinProfile: String, Codable, CaseIterable, Sendable, Identifiable {
    case oilyAcne = "Oily / Acne-Prone"
    case dryDehydrated = "Dry / Dehydrated"
    case sensitive = "Sensitive / Reactive"
    case combination = "Combination"
    case balanced = "Balanced / Normal"

    var id: String { rawValue }
    var artwork: String {
        switch self {
        case .oilyAcne:              return "art_skin_oily_drop"
        case .dryDehydrated:         return "art_skin_dry_petal"
        case .sensitive:             return "art_skin_sensitive_leaf"
        case .combination, .balanced:return "art_skin_balanced_dew"
        }
    }
}

enum ToxinShield: String, Codable, CaseIterable, Sendable, Identifiable {
    case seedOils = "Refined Seed Oils"
    case syntheticDyes = "Synthetic Dyes"
    case gutEmulsifiers = "Gut Emulsifiers"
    case endocrineDisruptors = "Endocrine Disruptors"
    case artificialSweeteners = "Artificial Sweeteners"
    case fragranceParfum = "Synthetic Fragrance"

    var id: String { rawValue }
    var artwork: String {
        switch self {
        case .seedOils:            return "art_shield_seed_oil"
        case .syntheticDyes, .artificialSweeteners: return "art_shield_synthetic_dye"
        case .endocrineDisruptors, .fragranceParfum: return "art_shield_endocrine"
        case .gutEmulsifiers:      return "art_shield_ultra_proc"
        }
    }
}

enum ShoppingCadence: String, Codable, CaseIterable, Sendable, Identifiable {
    case daily = "Few items daily"
    case weekly = "Weekly grocery run"
    case familyBulk = "Family bulk restock"
    case skincareRefresh = "Skincare routine audit"

    var id: String { rawValue }
}

enum AIPersonality: String, Codable, CaseIterable, Sendable, Identifiable {
    case brutalHonest = "Brutal Honest"
    case trainer = "Disappointed Trainer"
    case genZ = "Sarcastic Gen-Z"
    case supportiveCoach = "Warm Nutritionist"

    var id: String { rawValue }
}

struct UserProfile: Codable, Sendable, Equatable {
    var goals: [HealthGoal]
    var diet: DietFramework
    var skinProfile: SkinProfile
    var activeShields: [ToxinShield]
    var personalBlacklist: [String]
    var shoppingCadence: ShoppingCadence
    var aiPersonality: AIPersonality
    var languageCode: String
    var colorTheme: AppColorTheme
    var hasCompletedOnboarding: Bool

    static let `default` = UserProfile(
        goals: [.cleanEating, .seedOilFree],
        diet: .wholeFood,
        skinProfile: .balanced,
        activeShields: [.seedOils, .syntheticDyes, .endocrineDisruptors, .gutEmulsifiers],
        personalBlacklist: ["Red 40", "Carrageenan", "Parabens"],
        shoppingCadence: .weekly,
        aiPersonality: .brutalHonest,
        languageCode: "en",
        colorTheme: .lightEmerald,
        hasCompletedOnboarding: false
    )

    static let presetBlacklistTokens: [String] = [
        "Red 40", "Yellow 5", "Yellow 6", "Carrageenan", "Aspartame",
        "Sucralose", "High Fructose Corn Syrup", "Palm Oil", "Canola Oil",
        "Soybean Oil", "Parabens", "Sodium Lauryl Sulfate", "Oxybenzone",
        "BHA", "BHT", "Titanium Dioxide", "Fragrance"
    ]

    var primaryGoalString: String {
        goals.map(\.rawValue).joined(separator: ", ")
    }
}
