import Foundation

enum ScoringThresholds {
    static let sugarLow: Double = 5.0
    static let sugarHigh: Double = 22.5
    static let satFatLow: Double = 1.5
    static let satFatHigh: Double = 5.0
    static let saltLow: Double = 0.3
    static let saltHigh: Double = 1.5
    static let calLow: Double = 160.0
    static let calHigh: Double = 360.0

    static let fiberGood: Double = 1.5
    static let fiberHigh: Double = 3.0
    static let proteinGood: Double = 3.0
    static let proteinHigh: Double = 8.0

    static let bevSugarLow: Double = 2.0
    static let bevSugarHigh: Double = 5.0
    static let bevSugarExtreme: Double = 8.0

    static let sugarExtreme: Double = 35.0
    static let satFatExtreme: Double = 10.0
}

enum ScoringEngine {
    private static let seedOilPattern = #"\b(canola|soybean|cottonseed|corn oil|rapeseed|safflower|sunflower|palm oil|palm kernel|vegetable oil|hydrogenated|partially hydrogenated)\b"#

    /// The same oils as they are written on labels outside English-speaking countries.
    private static let localSeedOilPattern = #"\b(?:zonnebloemolie|raapzaadolie|koolzaadolie|palmolie|sojaolie|solrosolja|rapsolja|palmolja|solsikkeolje|rapsolje|palmeolje|solsikkeolie|rapsolie|palmeolie|auringonkukkaöljy|rypsiöljy|palmuöljy|olej (?:palmowy|rzepakowy|słonecznikowy|sojowy)|ayçiçek yağı|palm yağı|kanola yağı|φοινικέλαιο|ηλιέλαιο|σογιέλαιο|minyak (?:sawit|kedelai|jagung|nabati)|(?:пальмова|соняшникова|ріпакова|соєва) олія|huile de (?:palme|tournesol|colza|soja))\b|زيت (?:النخيل|نخيل|دوار الشمس|الصويا|الذرة)|팜유|대두유|카놀라유|해바라기유|パーム油|植物油脂|大豆油|なたね油|ひまわり油"#

    static func detectSeedOils(ingredients: String, productName: String) -> Bool {
        if !ingredients.isEmpty && ingredients.range(of: seedOilPattern, options: [.regularExpression, .caseInsensitive]) != nil {
            return true
        }
        if ingredients.range(of: localSeedOilPattern, options: [.regularExpression, .caseInsensitive]) != nil {
            return true
        }
        return productName.range(of: seedOilPattern, options: [.regularExpression, .caseInsensitive]) != nil
    }

    static func detectBlacklistMatches(facts: ProductFacts, blacklist: [String]) -> [String] {
        guard !blacklist.isEmpty else { return [] }
        let haystack = [
            facts.name,
            facts.ingredientsText,
            facts.additives.map { "\($0.code) \($0.name)" }.joined(separator: " "),
            facts.cosmeticIngredients.map(\.name).joined(separator: " ")
        ]
        .joined(separator: " ")
        .lowercased()

        return blacklist.filter { token in
            let trimmed = token.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            return !trimmed.isEmpty && haystack.contains(trimmed)
        }
    }

    static func scoreProduct(_ facts: ProductFacts, profile: UserProfile = .default) -> ProductVerdict {
        var verdict: ProductVerdict
        if facts.category == .cosmetic {
            verdict = scoreCosmetic(facts, skinType: profile.skinProfile.rawValue, shields: profile.activeShields)
        } else {
            verdict = scoreFood(facts, goal: profile.primaryGoalString, diet: profile.diet.rawValue, shields: profile.activeShields)
        }

        if profile.diet == .halal {
            verdict = addingHalalRows(to: verdict, facts: facts)
        }

        let blacklistHits = detectBlacklistMatches(facts: facts, blacklist: profile.personalBlacklist)
        if !blacklistHits.isEmpty {
            var negatives = verdict.negatives
            negatives.insert(
                FactRowData(
                    id: "personal_blacklist",
                    labelKey: "row_blacklist",
                    descKey: "desc_blacklist_hit",
                    valueText: "\(blacklistHits.count)",
                    level: .bad,
                    detailItems: blacklistHits
                ),
                at: 0
            )
            let cappedScore = min(verdict.score, 29)
            verdict = ProductVerdict(
                score: cappedScore,
                verdict: verdictForScore(cappedScore),
                negatives: negatives,
                positives: verdict.positives,
                overview: verdict.overview,
                roast: verdict.roast,
                alternatives: verdict.alternatives,
                hasEstimates: verdict.hasEstimates,
                cappedBy: min(verdict.cappedBy ?? 100, 29),
                servingSizeText: verdict.servingSizeText,
                isCosmetic: verdict.isCosmetic,
                breakdown: verdict.breakdown,
                keyTakeaways: verdict.keyTakeaways,
                triggeredBlacklistMatches: blacklistHits,
                bodyEffects: EffectRules.evaluate(facts)
            )
        } else {
            verdict.bodyEffects = EffectRules.evaluate(facts)
        }

        if verdict.alternatives.isEmpty && verdict.score < 75 {
            verdict.alternatives = VerifiedSwapsDatabase
                .findSwaps(for: facts.name, isCosmetic: facts.category == .cosmetic)
                .map { $0.toAlternative() }
        }
        return verdict
    }

    /// Adds rows only. The health score stays the same, because halal is not a health measure.
    private static func addingHalalRows(to verdict: ProductVerdict, facts: ProductFacts) -> ProductVerdict {
        let halal = HalalChecker.evaluate(facts)
        guard !halal.isEmpty else { return verdict }
        var rows: [FactRowData] = []
        if !halal.avoid.isEmpty {
            rows.append(FactRowData(id: "diet_conflict", labelKey: "row_halal_avoid", descKey: "desc_halal_avoid", valueText: "!", level: .bad, detailItems: halal.avoid))
        }
        if !halal.check.isEmpty {
            rows.append(FactRowData(id: "halal_check", labelKey: "row_halal_check", descKey: "desc_halal_check", valueText: "?", level: .moderate, detailItems: halal.check))
        }
        return ProductVerdict(
            score: verdict.score,
            verdict: verdict.verdict,
            negatives: rows + verdict.negatives,
            positives: verdict.positives,
            overview: verdict.overview,
            roast: verdict.roast,
            alternatives: verdict.alternatives,
            hasEstimates: verdict.hasEstimates,
            cappedBy: verdict.cappedBy,
            servingSizeText: verdict.servingSizeText,
            isCosmetic: verdict.isCosmetic,
            breakdown: verdict.breakdown,
            keyTakeaways: verdict.keyTakeaways
        )
    }

    static func scoreFood(
        _ facts: ProductFacts,
        goal: String? = nil,
        diet: String? = nil,
        shields: [ToxinShield] = []
    ) -> ProductVerdict {
        let nameLower = facts.name.lowercased()
        let isWater = (facts.category == .beverage || nameLower.contains("water") || nameLower.contains("ماء"))
            && (facts.nutrition?.kcal ?? 0) <= 5
            && (facts.nutrition?.sugarG ?? 0) <= 0.1
            && facts.additives.isEmpty

        if isWater {
            return ProductVerdict(
                score: 100,
                verdict: .excellent,
                negatives: [],
                positives: [
                    FactRowData(id: "sugar", labelKey: "row_sugar", descKey: "desc_sugar_low", valueText: "0 g", level: .good, scalePosition: 0.0),
                    FactRowData(id: "additives", labelKey: "row_additives", descKey: "desc_no_additives", valueText: "0", level: .good, scalePosition: 0.0),
                    FactRowData(id: "calories", labelKey: "row_calories", descKey: "desc_calories_low", valueText: "0 kcal", level: .good, scalePosition: 0.0),
                ],
                overview: "Pure water with zero calories, zero sugar, and zero additives.",
                roast: "Pure hydration excellence. Nothing cleaner exists.",
                hasEstimates: false,
                isCosmetic: false,
                bodyEffects: [BodyEffect(key: "effect_steady_energy", level: .good, iconName: "botanicalLeaf")]
            )
        }

        let isBev = facts.category == .beverage ||
            ["juice", "soda", "drink", "cola", "coke", "pepsi", "sprite", "fanta", "tea", "beverage", "gatorade", "water"]
            .contains { nameLower.contains($0) }

        var nutritionScore = 30.0
        var badEnergy = 0.0, badSugar = 0.0, badSatFat = 0.0, badSalt = 0.0
        var goodFiber = 0.0, goodProtein = 0.0

        if let nut = facts.nutrition {
            if let kcal = nut.kcal {
                badEnergy = isBev
                    ? (kcal <= 0 ? 0.0 : clamp((kcal / 200.0) * 10.0, 0.0, 10.0))
                    : (kcal <= 80 ? 0.0 : clamp(((kcal - 80.0) / 720.0) * 10.0, 0.0, 10.0))
            }
            if let sugar = nut.sugarG {
                badSugar = isBev
                    ? (sugar <= 0 ? 0.0 : clamp((sugar / 6.0) * 10.0, 0.0, 10.0))
                    : (sugar <= 4.5 ? 0.0 : clamp(((sugar - 4.5) / 40.5) * 10.0, 0.0, 10.0))
            }
            if let satFat = nut.satFatG {
                badSatFat = satFat <= 1.0 ? 0.0 : clamp(((satFat - 1.0) / 9.0) * 10.0, 0.0, 10.0)
            }
            if let salt = nut.saltG {
                badSalt = salt <= 0.2 ? 0.0 : clamp(((salt - 0.2) / 1.8) * 10.0, 0.0, 10.0)
            }
            if let fiber = nut.fiberG {
                goodFiber = fiber <= 0.9 ? 0.0 : clamp(((fiber - 0.9) / 3.8) * 5.0, 0.0, 5.0)
            }
            if let protein = nut.proteinG {
                goodProtein = protein <= 1.6 ? 0.0 : clamp(((protein - 1.6) / 6.4) * 5.0, 0.0, 5.0)
            }
            let totalBad = badEnergy + badSugar + badSatFat + badSalt
            let totalGood = goodFiber + goodProtein
            nutritionScore = clamp(60.0 * (1.0 - (totalBad - totalGood + 10.0) / 50.0), 0.0, 60.0)
        }

        let hasHighAdditive = facts.additives.contains { $0.risk == .high }
        let hasModAdditive = facts.additives.contains { $0.risk == .moderate }
        let modCount = facts.additives.filter { $0.risk == .moderate }.count
        let limCount = facts.additives.filter { $0.risk == .limited }.count

        let additiveScore: Double
        if facts.additives.isEmpty {
            additiveScore = facts.novaGroup == 4 ? 18.0 : 30.0
        } else if hasHighAdditive {
            additiveScore = 0.0
        } else if hasModAdditive {
            additiveScore = clamp(15.0 - Double(modCount - 1) * 3.0, 5.0, 15.0)
        } else {
            let base = facts.novaGroup == 4 ? 15.0 : 30.0
            additiveScore = clamp(base - Double(limCount) * 3.0, facts.novaGroup == 4 ? 5.0 : 20.0, base)
        }

        var processingScore = 5.0
        if facts.novaGroup == 1 || facts.novaGroup == 2 {
            processingScore = 10.0
        } else if facts.novaGroup == 3 {
            processingScore = 6.0
        } else if facts.novaGroup == 4 {
            processingScore = 0.0
        }
        if facts.isOrganic {
            processingScore = clamp(processingScore + 3.0, 0.0, 10.0)
        }

        var finalScore = max(0, min(100, Int((nutritionScore + additiveScore + processingScore).rounded())))
        var cappedBy: Int? = nil

        func applyCap(_ cap: Int) {
            finalScore = min(finalScore, cap)
            cappedBy = cappedBy.map { min($0, cap) } ?? cap
        }

        if hasHighAdditive { applyCap(49) }
        else if hasModAdditive { applyCap(74) }

        let sugar = facts.nutrition?.sugarG
        let satFat = facts.nutrition?.satFatG

        if isBev, let sugar {
            if sugar > ScoringThresholds.bevSugarExtreme { applyCap(14) }
            else if sugar > ScoringThresholds.bevSugarHigh { applyCap(24) }
            else if sugar > ScoringThresholds.bevSugarLow { applyCap(49) }
        }

        let isUltraConfectionery = (sugar ?? 0) > ScoringThresholds.sugarExtreme
            || ((sugar ?? 0) > 25.0 && (satFat ?? 0) > 7.0)
        if isUltraConfectionery {
            applyCap(24)
        } else if let sugar, sugar > ScoringThresholds.sugarHigh {
            applyCap(39)
        }

        let hasSeedOils = detectSeedOils(ingredients: facts.ingredientsText, productName: facts.name)
        if hasSeedOils {
            applyCap(shields.contains(.seedOils) ? 39 : 44)
        }

        if facts.isDataIncomplete {
            applyCap(45)
        }
        if facts.novaGroup == 4 {
            applyCap(54)
        }

        var capReasonKey: String? = nil
        switch cappedBy {
        case 49: capReasonKey = "cap_high_risk_additive"
        case 74: capReasonKey = "cap_mod_risk_additive"
        case 14, 24: capReasonKey = "cap_sugary_drink"
        case 39: capReasonKey = hasSeedOils ? "cap_seed_oils" : "cap_sugary_food"
        case 44: capReasonKey = "cap_seed_oils"
        case 45: capReasonKey = "cap_incomplete_data"
        case 54: capReasonKey = "cap_ultra_processed"
        default: break
        }

        let breakdown = ScoreBreakdown(
            nutrition: nutritionScore,
            additives: additiveScore,
            processing: processingScore,
            cappedAt: cappedBy,
            capReasonKey: capReasonKey,
            nutritionBadPoints: ["energy": badEnergy, "sugar": badSugar, "sat_fat": badSatFat, "salt": badSalt],
            nutritionGoodPoints: ["fiber": goodFiber, "protein": goodProtein]
        )

        var negatives: [FactRowData] = []
        var positives: [FactRowData] = []

        if let nut = facts.nutrition {
            if let s = nut.sugarG {
                let pos = scalePosition(value: s, low: ScoringThresholds.sugarLow, high: ScoringThresholds.sugarHigh, maxVal: 45.0)
                if s > ScoringThresholds.sugarHigh {
                    negatives.append(FactRowData(id: "sugar", labelKey: "row_sugar", descKey: "desc_sugar_high", valueText: "\(fmt(s)) g", level: .bad, scalePosition: pos, value: s))
                } else if s > ScoringThresholds.sugarLow {
                    negatives.append(FactRowData(id: "sugar", labelKey: "row_sugar", descKey: "desc_sugar_mod", valueText: "\(fmt(s)) g", level: .moderate, scalePosition: pos, value: s))
                } else {
                    positives.append(FactRowData(id: "sugar", labelKey: "row_sugar", descKey: "desc_sugar_low", valueText: "\(fmt(s)) g", level: .good, scalePosition: pos, value: s))
                }
            }
            if let sf = nut.satFatG {
                let pos = scalePosition(value: sf, low: ScoringThresholds.satFatLow, high: ScoringThresholds.satFatHigh, maxVal: 12.0)
                if sf > ScoringThresholds.satFatHigh {
                    negatives.append(FactRowData(id: "sat_fat", labelKey: "row_sat_fat", descKey: "desc_sat_fat_high", valueText: "\(fmt(sf)) g", level: .bad, scalePosition: pos, value: sf))
                } else if sf > ScoringThresholds.satFatLow {
                    negatives.append(FactRowData(id: "sat_fat", labelKey: "row_sat_fat", descKey: "desc_sat_fat_mod", valueText: "\(fmt(sf)) g", level: .moderate, scalePosition: pos, value: sf))
                } else {
                    positives.append(FactRowData(id: "sat_fat", labelKey: "row_sat_fat", descKey: "desc_sat_fat_low", valueText: "\(fmt(sf)) g", level: .good, scalePosition: pos, value: sf))
                }
            }
            if let salt = nut.saltG {
                let pos = scalePosition(value: salt, low: ScoringThresholds.saltLow, high: ScoringThresholds.saltHigh, maxVal: 3.0)
                if salt > ScoringThresholds.saltHigh {
                    negatives.append(FactRowData(id: "salt", labelKey: "row_salt", descKey: "desc_salt_high", valueText: "\(fmt(salt)) g", level: .bad, scalePosition: pos, value: salt))
                } else if salt > ScoringThresholds.saltLow {
                    negatives.append(FactRowData(id: "salt", labelKey: "row_salt", descKey: "desc_salt_mod", valueText: "\(fmt(salt)) g", level: .moderate, scalePosition: pos, value: salt))
                } else {
                    positives.append(FactRowData(id: "salt", labelKey: "row_salt", descKey: "desc_salt_low", valueText: "\(fmt(salt)) g", level: .good, scalePosition: pos, value: salt))
                }
            }
            if let cal = nut.kcal {
                let pos = scalePosition(value: cal, low: ScoringThresholds.calLow, high: ScoringThresholds.calHigh, maxVal: 650.0)
                if cal > ScoringThresholds.calHigh {
                    negatives.append(FactRowData(id: "calories", labelKey: "row_calories", descKey: "desc_calories_high", valueText: "\(Int(cal.rounded())) kcal", level: .bad, scalePosition: pos, value: cal))
                } else if cal > ScoringThresholds.calLow {
                    negatives.append(FactRowData(id: "calories", labelKey: "row_calories", descKey: "desc_calories_mod", valueText: "\(Int(cal.rounded())) kcal", level: .moderate, scalePosition: pos, value: cal))
                } else {
                    positives.append(FactRowData(id: "calories", labelKey: "row_calories", descKey: "desc_calories_low", valueText: "\(Int(cal.rounded())) kcal", level: .good, scalePosition: pos, value: cal))
                }
            }
            if let fib = nut.fiberG, fib >= ScoringThresholds.fiberHigh {
                positives.append(FactRowData(id: "fiber", labelKey: "row_fiber", descKey: "desc_fiber_high", valueText: "\(fmt(fib)) g", level: .good, scalePosition: clamp(fib / 10.0, 0, 1), value: fib))
            }
            if let pro = nut.proteinG, pro >= ScoringThresholds.proteinHigh {
                positives.append(FactRowData(id: "protein", labelKey: "row_protein", descKey: "desc_protein_high", valueText: "\(fmt(pro)) g", level: .good, scalePosition: clamp(pro / 25.0, 0, 1), value: pro))
            }
        }

        if facts.additives.isEmpty {
            positives.append(FactRowData(id: "additives", labelKey: "row_additives", descKey: "desc_no_additives", valueText: "0", level: .good))
        } else {
            let details = facts.additives.map { [$0.code, $0.name].filter { !$0.isEmpty }.joined(separator: " ") }
            if hasHighAdditive {
                negatives.append(FactRowData(id: "additives", labelKey: "row_additives", descKey: "desc_additives_high", valueText: "\(facts.additives.count)", level: .bad, detailItems: details))
            } else if hasModAdditive {
                negatives.append(FactRowData(id: "additives", labelKey: "row_additives", descKey: "desc_additives_mod", valueText: "\(facts.additives.count)", level: .moderate, detailItems: details))
            } else {
                negatives.append(FactRowData(id: "additives", labelKey: "row_additives_limited", descKey: "desc_additives_limited", valueText: "\(facts.additives.count)", level: .moderate, detailItems: details))
            }
        }

        if let nova = facts.novaGroup {
            if nova == 4 {
                negatives.append(FactRowData(id: "processing", labelKey: "row_processing", descKey: "desc_ultra_processed", valueText: "NOVA 4", level: .bad))
            } else if nova == 3 {
                negatives.append(FactRowData(id: "processing", labelKey: "row_processing", descKey: "desc_processed", valueText: "NOVA 3", level: .moderate))
            } else if nova == 1 || nova == 2 {
                positives.append(FactRowData(id: "processing", labelKey: "row_processing", descKey: "desc_unprocessed", valueText: "NOVA \(nova)", level: .good))
            }
        }

        if facts.isOrganic {
            positives.append(FactRowData(id: "organic", labelKey: "row_organic", descKey: "desc_organic", valueText: "✓", level: .good))
        }
        if hasSeedOils {
            negatives.insert(FactRowData(id: "seed_oils", labelKey: "row_seed_oils", descKey: "desc_seed_oils_flagged", valueText: "Seed Oils", level: .bad, scalePosition: 1.0), at: 0)
        }
        if facts.isDataIncomplete {
            negatives.append(FactRowData(id: "incomplete_data", labelKey: "row_incomplete_data", descKey: "desc_incomplete_data", valueText: "Unverified", level: .moderate))
        }

        negatives.sort { $0.level > $1.level }

        if let goal, !goal.isEmpty {
            let g = goal.lowercased()
            if g.contains("sugar") || g.contains("weight") {
                prioritizeRows(&negatives, ids: ["calories", "sugar"])
            } else if g.contains("seed") || g.contains("gut") || g.contains("clean") {
                prioritizeRows(&negatives, ids: ["seed_oils", "additives", "processing"])
            }
        }

        if let diet, !diet.isEmpty, diet.lowercased() != "no strict diet" {
            let d = diet.lowercased()
            let combined = (facts.name + " " + facts.ingredientsText).lowercased()
            if d.contains("plant") || d.contains("vegan") {
                if ["milk", "cheese", "whey", "egg", "gelatin", "beef", "chicken", "pork"].contains(where: { combined.contains($0) }) {
                    negatives.insert(FactRowData(id: "diet_conflict", labelKey: "row_diet_conflict", descKey: "desc_diet_animal", valueText: "!", level: .bad), at: 0)
                }
            } else if d.contains("gluten") {
                if ["wheat", "barley", "rye"].contains(where: { combined.contains($0) }) {
                    negatives.insert(FactRowData(id: "diet_conflict", labelKey: "row_diet_conflict", descKey: "desc_diet_gluten", valueText: "!", level: .bad), at: 0)
                }
            }
        }

        let hasEstimates = facts.sources.values.contains(.aiEstimate)
        let servingText = facts.servingSizeG.map { "\(Int($0.rounded())) g" }

        return ProductVerdict(
            score: finalScore,
            verdict: verdictForScore(finalScore),
            negatives: negatives,
            positives: positives,
            overview: "",
            roast: nil,
            hasEstimates: hasEstimates,
            cappedBy: cappedBy,
            servingSizeText: servingText,
            isCosmetic: false,
            breakdown: breakdown
        )
    }

    static func scoreCosmetic(
        _ facts: ProductFacts,
        skinType: String? = nil,
        shields: [ToxinShield] = []
    ) -> ProductVerdict {
        let ingredients = facts.cosmeticIngredients
        let highRisk = ingredients.filter { $0.risk == .high }
        let modRisk = ingredients.filter { $0.risk == .moderate }
        let limRisk = ingredients.filter { $0.risk == .limited }
        let helpers = ingredients.filter { $0.concerns.contains(.helper) }
        let poreCloggers = ingredients.filter { $0.concerns.contains(.pores) }
        let fragrances = ingredients.filter { $0.concerns.contains(.fragrance) }
        let irritants = ingredients.filter { $0.concerns.contains(.irritant) }
        let hormones = ingredients.filter { $0.concerns.contains(.hormones) }

        var score: Int
        if !highRisk.isEmpty {
            score = max(10, min(24, 24 - (highRisk.count - 1) * 4))
        } else if !modRisk.isEmpty {
            score = max(25, min(49, 49 - (modRisk.count - 1) * 6))
        } else if !limRisk.isEmpty {
            score = max(50, min(74, 74 - (limRisk.count - 1) * 6))
        } else {
            score = min(100, 85 + (helpers.isEmpty ? 0 : 8) + (fragrances.isEmpty ? 7 : 0))
        }

        var negatives: [FactRowData] = []
        var positives: [FactRowData] = []

        if !hormones.isEmpty {
            negatives.append(FactRowData(id: "hormones", labelKey: "row_hormones", descKey: "desc_hormones", valueText: "\(hormones.count)", level: .bad, detailItems: hormones.map(\.name)))
        }
        if !irritants.isEmpty {
            let isHigh = irritants.contains { $0.risk == .high }
            negatives.append(FactRowData(id: "irritants", labelKey: "row_irritants", descKey: "desc_irritants", valueText: "\(irritants.count)", level: isHigh ? .bad : .moderate, detailItems: irritants.map(\.name)))
        }
        if !poreCloggers.isEmpty {
            negatives.append(FactRowData(id: "pores", labelKey: "row_pores", descKey: "desc_pores_high", valueText: "\(poreCloggers.count)", level: .moderate, detailItems: poreCloggers.map(\.name)))
        } else {
            positives.append(FactRowData(id: "pores", labelKey: "row_pores", descKey: "desc_pores_low", valueText: "✓", level: .good))
        }
        if !fragrances.isEmpty {
            let level: FactLevel = shields.contains(.fragranceParfum) ? .bad : .moderate
            negatives.append(FactRowData(id: "fragrance", labelKey: "row_fragrance", descKey: "desc_fragrance_yes", valueText: "Parfum", level: level, detailItems: fragrances.map(\.name)))
        } else {
            positives.append(FactRowData(id: "fragrance", labelKey: "row_fragrance", descKey: "desc_fragrance_no", valueText: "✓", level: .good))
        }
        if !helpers.isEmpty {
            positives.append(FactRowData(id: "skin_helpers", labelKey: "row_skin_helpers", descKey: "desc_skin_helpers", valueText: "\(helpers.count)", level: .good, detailItems: helpers.map(\.name)))
        }

        if let skinType, !skinType.isEmpty {
            let st = skinType.lowercased()
            if st.contains("oily") && !poreCloggers.isEmpty {
                negatives.insert(FactRowData(id: "skin_type", labelKey: "row_skin_type", descKey: "desc_skin_oily_clog", valueText: "!", level: .moderate), at: 0)
            } else if st.contains("dry") && !helpers.isEmpty {
                positives.insert(FactRowData(id: "skin_type", labelKey: "row_skin_type", descKey: "desc_skin_dry_helper", valueText: "✓", level: .good), at: 0)
            } else if st.contains("sensitive") && (!irritants.isEmpty || !fragrances.isEmpty) {
                negatives.insert(FactRowData(id: "skin_type", labelKey: "row_skin_type", descKey: "desc_skin_sensitive_irritate", valueText: "!", level: .bad), at: 0)
            }
        }

        negatives.sort { $0.level > $1.level }

        return ProductVerdict(
            score: score,
            verdict: verdictForScore(score),
            negatives: negatives,
            positives: positives,
            overview: "",
            roast: nil,
            hasEstimates: facts.sources.values.contains(.aiEstimate),
            isCosmetic: true
        )
    }

    static func verdictForScore(_ score: Int) -> Verdict {
        if score >= 75 { return .excellent }
        if score >= 50 { return .good }
        if score >= 25 { return .poor }
        return .bad
    }

    /// Piecewise 4-zone scale mapper matching `NutritionScaleBar` quartiles:
    /// [0.04, 0.50] = green (<= low), (0.50, 0.75] = orange (<= high), (0.75, 0.97] = red (> high).
    static func scalePosition(value: Double, low: Double, high: Double, maxVal: Double) -> Double {
        if value <= low {
            let ratio = Swift.max(0.0, value) / Swift.max(low, 0.0001)
            return clamp(0.04 + ratio * 0.46, 0.04, 0.50)
        } else if value <= high {
            let ratio = (value - low) / Swift.max(high - low, 0.0001)
            return clamp(0.50 + ratio * 0.25, 0.501, 0.75)
        } else {
            let ratio = (value - high) / Swift.max(maxVal - high, 0.0001)
            return clamp(0.75 + Swift.min(1.0, ratio) * 0.22, 0.751, 0.97)
        }
    }

    private static func clamp(_ val: Double, _ low: Double, _ high: Double) -> Double {
        max(low, min(high, val))
    }

    private static func fmt(_ val: Double) -> String {
        val == val.rounded() ? "\(Int(val))" : String(format: "%.1f", val)
    }

    private static func prioritizeRows(_ list: inout [FactRowData], ids: [String]) {
        let high = list.filter { ids.contains($0.id) }
        let rest = list.filter { !ids.contains($0.id) }
        list = high + rest
    }
}
