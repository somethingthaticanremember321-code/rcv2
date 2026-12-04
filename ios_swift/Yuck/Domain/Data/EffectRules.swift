import Foundation

enum EffectRules {
    static func evaluate(_ facts: ProductFacts) -> [BodyEffect] {
        if facts.category == .cosmetic {
            var skinEffects: [BodyEffect] = []
            let hormones = facts.cosmeticIngredients.contains { $0.concerns.contains(.hormones) }
            let helpers = facts.cosmeticIngredients.contains { $0.concerns.contains(.helper) }
            let pores = facts.cosmeticIngredients.contains { $0.concerns.contains(.pores) }
            let fragrance = facts.cosmeticIngredients.contains { $0.concerns.contains(.fragrance) }
            if hormones {
                skinEffects.append(BodyEffect(key: "effect_skin_hormone", level: .bad, iconName: "hormoneRing"))
            }
            if pores {
                skinEffects.append(BodyEffect(key: "effect_skin_pores", level: .moderate, iconName: "poreDot"))
            }
            if fragrance {
                skinEffects.append(BodyEffect(key: "effect_skin_fragrance", level: .moderate, iconName: "fragranceMist"))
            }
            if helpers {
                skinEffects.append(BodyEffect(key: "effect_skin_barrier", level: .good, iconName: "cosmeticDrop"))
            }
            return Array(skinEffects.sorted { $0.level > $1.level }.prefix(3))
        }

        var effects: [BodyEffect] = []
        let n = facts.nutrition
        let isBeverage = facts.category == .beverage

        if let n {
            let sugarThreshold = isBeverage ? 6.0 : 22.5
            if let sugar = n.sugarG, sugar > sugarThreshold {
                effects.append(BodyEffect(key: "effect_sugar_spike", level: .bad, iconName: "flameEnergy"))
            } else if let sugar = n.sugarG, sugar <= 5.0, let fiber = n.fiberG, fiber >= 3.0 {
                effects.append(BodyEffect(key: "effect_steady_energy", level: .good, iconName: "botanicalLeaf"))
            }

            if let satFat = n.satFatG, satFat > 5.0 {
                effects.append(BodyEffect(key: "effect_sat_fat", level: .moderate, iconName: "fatDroplet"))
            }

            if let salt = n.saltG, salt > 1.5 {
                effects.append(BodyEffect(key: "effect_salt", level: .bad, iconName: "saltCrystal"))
            }

            if let protein = n.proteinG, protein >= 8.0 {
                effects.append(BodyEffect(key: "effect_protein", level: .good, iconName: "proteinBolt"))
            }
        }

        let hasEmulsifier = facts.additives.contains {
            let code = $0.code.uppercased().replacingOccurrences(of: " ", with: "")
            return code == "E466" || code == "E433" || code == "E407"
        }
        if hasEmulsifier {
            effects.append(BodyEffect(key: "effect_emulsifier_gut", level: .moderate, iconName: "flaskToxin"))
        }

        let hasSeedOil = facts.ingredientsText.range(
            of: #"\b(canola|soybean|cottonseed|corn oil|rapeseed|safflower|sunflower|palm oil|hydrogenated)\b"#,
            options: [.regularExpression, .caseInsensitive]
        ) != nil
        if hasSeedOil {
            effects.append(BodyEffect(key: "effect_seed_oil_inflam", level: .bad, iconName: "seedOilDrop"))
        }

        if facts.novaGroup == 4 {
            effects.append(BodyEffect(key: "effect_ultra_processed", level: .moderate, iconName: "factoryNova"))
        }

        return Array(effects.sorted { $0.level > $1.level }.prefix(3))
    }
}
