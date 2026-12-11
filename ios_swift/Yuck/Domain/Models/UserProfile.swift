import Foundation

enum HealthGoal: String, Codable, CaseIterable, Sendable, Identifiable {
    case cleanEating = "Clean Eating"
    case radiantSkin = "Radiant Skin"
    case gutBalance = "Gut Balance"
    case familySafety = "Family Safety"
    case sugarControl = "Sugar Control"
    case seedOilFree = "Seed-Oil Free"

    var id: String { rawValue }

    /// Everyday consumer title for onboarding cards.
    var plainTitle: String {
        switch self {
        case .cleanEating:  return "Eat cleaner food"
        case .radiantSkin:  return "Clearer, calmer skin"
        case .gutBalance:   return "Feel less bloated"
        case .familySafety: return "Shop safer for family"
        case .sugarControl: return "Watch hidden sugars"
        case .seedOilFree:  return "Avoid cheap seed oils"
        }
    }

    var plainSubtitle: String {
        switch self {
        case .cleanEating:  return "Spot hidden sugar, dyes & junk"
        case .radiantSkin:  return "Skip pore-cloggers & harsh fragrance"
        case .gutBalance:   return "Avoid gums & stomach irritants"
        case .familySafety: return "Quick safe swaps for kids & home"
        case .sugarControl: return "Catch sneaky syrups in drinks & snacks"
        case .seedOilFree:  return "Spot canola, corn & soybean oils"
        }
    }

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

    var plainTitle: String {
        switch self {
        case .none:       return "Eat a bit of everything"
        case .wholeFood:  return "Mostly whole, simple foods"
        case .lowSugar:   return "Low-sugar or keto"
        case .plantBased: return "Plant-based / vegan"
        case .glutenFree: return "Gluten-free"
        case .halal:      return "Halal"
        }
    }

    var plainSubtitle: String {
        switch self {
        case .none:       return "Just show what's unhealthy"
        case .wholeFood:  return "Real ingredients over factory fillers"
        case .lowSugar:   return "Flag sugar spikes & refined carbs"
        case .plantBased: return "Alert me on meat, dairy or egg ingredients"
        case .glutenFree: return "Flag wheat, barley & hidden gluten"
        case .halal:      return "Flag pork, gelatin & non-halal additives"
        }
    }

    var artwork: String {
        switch self {
        case .wholeFood:  return "art_diet_wholefood"
        case .plantBased: return "art_diet_plantbased"
        case .lowSugar:   return "art_diet_lowsugar"
        case .glutenFree: return "art_diet_glutenfree"
        case .halal:      return "art_cat_pantry"
        case .none:       return "art_cat_breakfast"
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

    var plainTitle: String {
        switch self {
        case .balanced:      return "Normal / balanced"
        case .oilyAcne:      return "Oily or breakout-prone"
        case .dryDehydrated: return "Dry or tight"
        case .sensitive:     return "Sensitive / reacts easily"
        case .combination:   return "Combination"
        }
    }

    var plainSubtitle: String {
        switch self {
        case .balanced:      return "Focus on clean overall formulas"
        case .oilyAcne:      return "Warn about pore-clogging oils"
        case .dryDehydrated: return "Highlight soothing, hydrating actives"
        case .sensitive:     return "Flag fragrance & harsh alcohols"
        case .combination:   return "Balance lighter moisturizers & cleansers"
        }
    }

    var artwork: String {
        switch self {
        case .oilyAcne:      return "art_skin_oily_drop"
        case .dryDehydrated: return "art_skin_dry_petal"
        case .sensitive:     return "art_skin_sensitive_leaf"
        case .combination:   return "art_cat_skincare"
        case .balanced:      return "art_skin_balanced_dew"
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

    var plainTitle: String {
        switch self {
        case .seedOils:             return "Seed oils"
        case .syntheticDyes:        return "Artificial food dyes"
        case .gutEmulsifiers:       return "Stomach-irritating gums"
        case .endocrineDisruptors:  return "Harsh skincare chemicals"
        case .artificialSweeteners: return "Fake sweeteners"
        case .fragranceParfum:      return "Added perfume & fragrance"
        }
    }

    var plainSubtitle: String {
        switch self {
        case .seedOils:             return "Canola, corn, soybean & vegetable oil"
        case .syntheticDyes:        return "Red 40, Yellow 5 & Yellow 6"
        case .gutEmulsifiers:       return "Carrageenan & factory thickeners"
        case .endocrineDisruptors:  return "Parabens, phthalates & questionable filters"
        case .artificialSweeteners: return "Aspartame & sucralose"
        case .fragranceParfum:      return "Undisclosed scent mixes in skincare"
        }
    }

    var artwork: String {
        switch self {
        case .seedOils:             return "art_shield_seed_oil"
        case .syntheticDyes:        return "art_shield_synthetic_dye"
        case .gutEmulsifiers:       return "art_shield_ultra_proc"
        case .endocrineDisruptors:  return "art_shield_endocrine"
        case .artificialSweeteners: return "art_ai_chemist_flask"
        case .fragranceParfum:      return "art_cat_bodycare"
        }
    }
}

enum ShoppingCadence: String, Codable, CaseIterable, Sendable, Identifiable {
    case daily = "Few items daily"
    case weekly = "Weekly grocery run"
    case familyBulk = "Family bulk restock"
    case skincareRefresh = "Skincare routine audit"

    var id: String { rawValue }

    var plainTitle: String {
        switch self {
        case .daily:           return "Daily quick grabs"
        case .weekly:          return "Weekly grocery run"
        case .familyBulk:      return "Family bulk restock"
        case .skincareRefresh: return "Skincare shelf audit"
        }
    }

    var plainSubtitle: String {
        switch self {
        case .daily:           return "On-the-go drinks, cafes & snacks"
        case .weekly:          return "Weekly staples, bread & pantry"
        case .familyBulk:      return "Kid-safe packs & home staples"
        case .skincareRefresh: return "Cleansers, SPF, body & hair"
        }
    }

    var sfSymbol: String {
        switch self {
        case .daily:           return "cup.and.saucer.fill"
        case .weekly:          return "cart.fill"
        case .familyBulk:      return "house.fill"
        case .skincareRefresh: return "drop.fill"
        }
    }
}

enum DailyRoutine: String, Codable, CaseIterable, Sendable, Identifiable {
    case busyDesk = "Busy Work & On-The-Go"
    case activeGym = "Active & Training"
    case familyHome = "Parent & Family Home"
    case homeCook = "Home Cook & Label Reader"

    var id: String { rawValue }

    var plainTitle: String {
        switch self {
        case .busyDesk:   return "Busy work & commute"
        case .activeGym:  return "Active & gym training"
        case .familyHome: return "Parent & family home"
        case .homeCook:   return "Home cook & chef"
        }
    }

    var plainSubtitle: String {
        switch self {
        case .busyDesk:   return "Fast grab-and-go clean swaps"
        case .activeGym:  return "Clean protein, electrolytes & recovery"
        case .familyHome: return "Dye-free kids snacks & gentle care"
        case .homeCook:   return "Clean oils, sauces & pantry basics"
        }
    }

    var sfSymbol: String {
        switch self {
        case .busyDesk:   return "briefcase.fill"
        case .activeGym:  return "figure.run"
        case .familyHome: return "figure.2.and.child.holdinghands"
        case .homeCook:   return "fork.knife"
        }
    }
}

enum AIPersonality: String, Codable, CaseIterable, Sendable, Identifiable {
    case brutalHonest = "Brutal Honest"
    case trainer = "Disappointed Trainer"
    case genZ = "Sarcastic Gen-Z"
    case supportiveCoach = "Warm Nutritionist"

    var id: String { rawValue }

    var plainTitle: String {
        switch self {
        case .brutalHonest:    return "Honest & Direct"
        case .trainer:         return "Strict Coach"
        case .genZ:            return "Playful & Witty"
        case .supportiveCoach: return "Warm & Encouraging"
        }
    }
}

struct UserProfile: Codable, Sendable, Equatable {
    var goals: [HealthGoal]
    var diet: DietFramework
    var skinProfile: SkinProfile
    var activeShields: [ToxinShield]
    var personalBlacklist: [String]
    var shoppingCadence: ShoppingCadence
    var dailyRoutine: DailyRoutine
    var livingFocus: [String]
    var aiPersonality: AIPersonality
    var languageCode: String
    var colorTheme: AppColorTheme
    var hasCompletedOnboarding: Bool
    var usePerServing: Bool
    var showFunnyRoast: Bool

    init(
        goals: [HealthGoal],
        diet: DietFramework,
        skinProfile: SkinProfile,
        activeShields: [ToxinShield],
        personalBlacklist: [String],
        shoppingCadence: ShoppingCadence,
        dailyRoutine: DailyRoutine = .busyDesk,
        livingFocus: [String] = [],
        aiPersonality: AIPersonality,
        languageCode: String,
        colorTheme: AppColorTheme,
        hasCompletedOnboarding: Bool,
        usePerServing: Bool = false,
        showFunnyRoast: Bool = false
    ) {
        self.goals = goals
        self.diet = diet
        self.skinProfile = skinProfile
        self.activeShields = activeShields
        self.personalBlacklist = personalBlacklist
        self.shoppingCadence = shoppingCadence
        self.dailyRoutine = dailyRoutine
        self.livingFocus = livingFocus
        self.aiPersonality = aiPersonality
        self.languageCode = languageCode
        self.colorTheme = colorTheme
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.usePerServing = usePerServing
        self.showFunnyRoast = showFunnyRoast
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.goals = try c.decodeIfPresent([HealthGoal].self, forKey: .goals) ?? [.cleanEating]
        self.diet = try c.decodeIfPresent(DietFramework.self, forKey: .diet) ?? .none
        self.skinProfile = try c.decodeIfPresent(SkinProfile.self, forKey: .skinProfile) ?? .balanced
        self.activeShields = try c.decodeIfPresent([ToxinShield].self, forKey: .activeShields) ?? [.seedOils, .syntheticDyes, .endocrineDisruptors]
        self.personalBlacklist = try c.decodeIfPresent([String].self, forKey: .personalBlacklist) ?? ["Red 40", "Canola Oil"]
        self.shoppingCadence = try c.decodeIfPresent(ShoppingCadence.self, forKey: .shoppingCadence) ?? .weekly
        self.dailyRoutine = try c.decodeIfPresent(DailyRoutine.self, forKey: .dailyRoutine) ?? .busyDesk
        self.livingFocus = try c.decodeIfPresent([String].self, forKey: .livingFocus) ?? []
        self.aiPersonality = try c.decodeIfPresent(AIPersonality.self, forKey: .aiPersonality) ?? .brutalHonest
        self.languageCode = try c.decodeIfPresent(String.self, forKey: .languageCode) ?? "en"
        self.colorTheme = try c.decodeIfPresent(AppColorTheme.self, forKey: .colorTheme) ?? .lightEmerald
        self.hasCompletedOnboarding = try c.decodeIfPresent(Bool.self, forKey: .hasCompletedOnboarding) ?? false
        self.usePerServing = try c.decodeIfPresent(Bool.self, forKey: .usePerServing) ?? false
        self.showFunnyRoast = try c.decodeIfPresent(Bool.self, forKey: .showFunnyRoast) ?? false
    }

    static let `default` = UserProfile(
        goals: [.cleanEating],
        diet: .none,
        skinProfile: .balanced,
        activeShields: [.seedOils, .syntheticDyes, .endocrineDisruptors],
        personalBlacklist: ["Red 40", "Canola Oil"],
        shoppingCadence: .weekly,
        dailyRoutine: .busyDesk,
        livingFocus: ["Quick grab-and-go swaps"],
        aiPersonality: .brutalHonest,
        languageCode: "en",
        colorTheme: .lightEmerald,
        hasCompletedOnboarding: false
    )

    static let presetLivingFocus: [String] = [
        "Quick grab-and-go swaps",
        "Kids & family lunchbox",
        "Budget-friendly clean picks",
        "Clean coffee & sweets",
        "Gym protein & hydration",
        "Fragrance-free home & body"
    ]

    static let presetBlacklistTokens: [String] = [
        "Red 40", "Yellow 5", "Yellow 6", "Canola Oil", "Soybean Oil",
        "High Fructose Corn Syrup", "Aspartame", "Sucralose", "Carrageenan",
        "Palm Oil", "Parabens", "Fragrance", "Peanuts", "Milk", "Soy", "Wheat"
    ]

    var primaryGoalString: String {
        goals.map(\.plainTitle).joined(separator: ", ")
    }
}
