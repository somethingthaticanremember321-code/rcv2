import Foundation

enum CosmeticDatabase {
    private static let knownIngredients: [String: (risk: RiskLevel, concerns: Set<SkinConcern>, explanation: String)] = [
        // HIGH RISK / HORMONE & IRRITANT CONCERNS
        "isobutylparaben":     (.high, [.hormones], "Paraben preservative flagged for potential estrogenic hormone disruption."),
        "isopropylparaben":    (.high, [.hormones], "Restricted paraben linked to endocrine interference."),
        "butylparaben":        (.high, [.hormones], "Long-chain paraben linked to hormone pathway mimicry."),
        "propylparaben":       (.high, [.hormones], "Widely flagged paraben with potential endocrine activity."),
        "oxybenzone":          (.high, [.hormones], "Chemical UV filter linked to hormone disruption and systemic absorption."),
        "benzophenone-3":      (.high, [.hormones], "Alternate INCI name for oxybenzone; hormone disruption concern."),
        "octinoxate":          (.high, [.hormones], "Chemical sunscreen filter with potential thyroid/endocrine concern."),
        "dmdm hydantoin":      (.high, [.irritant], "Formaldehyde-releasing preservative that can trigger contact dermatitis."),
        "diazolidinyl urea":   (.high, [.irritant], "Formaldehyde-donating preservative linked to skin sensitization."),
        "imidazolidinyl urea": (.high, [.irritant], "Formaldehyde-releasing antimicrobial preservative."),
        "quaternium-15":       (.high, [.irritant], "Strong contact allergen that releases trace formaldehyde."),
        "methylisothiazolinone": (.high, [.irritant], "Potent skin sensitizer restricted from leave-on cosmetics in the EU."),
        "methylchloroisothiazolinone": (.high, [.irritant], "Potent allergenic preservative best avoided in leave-on care."),
        "sodium lauryl sulfate": (.high, [.irritant], "Harsh anionic surfactant that can strip skin barrier lipids."),
        "bha":                 (.high, [.hormones], "Synthetic antioxidant linked to endocrine concerns."),

        // MODERATE RISK / FRAGRANCE / PORES
        "fragrance":           (.moderate, [.fragrance], "Undisclosed blend of up to dozens of scent chemicals; top allergen trigger."),
        "parfum":              (.moderate, [.fragrance], "Undisclosed scent blend; may contain phthalates or sensitizers."),
        "linalool":            (.moderate, [.fragrance], "Fragrance terpene that oxidizes into a common contact allergen."),
        "limonene":            (.moderate, [.fragrance], "Citrus scent compound that may irritate sensitive skin."),
        "citronellol":         (.moderate, [.fragrance], "Declarable EU fragrance allergen."),
        "geraniol":            (.moderate, [.fragrance], "Floral fragrance compound flagged for sensitive skin."),
        "eugenol":             (.moderate, [.fragrance], "Clove-derived fragrance allergen."),
        "bht":                 (.moderate, [.hormones], "Synthetic preservative/antioxidant under ongoing endocrine review."),
        "alcohol denat":       (.moderate, [.irritant], "Drying solvent alcohol that can weaken dry or compromised skin barriers."),
        "denatured alcohol":   (.moderate, [.irritant], "Fast-evaporating solvent that may cause dryness and irritation."),
        "isopropyl myristate": (.moderate, [.pores], "High comedogenic rating (5/5); frequently triggers clogged pores/acne."),
        "isopropyl palmitate": (.moderate, [.pores], "Comedogenic ester likely to congest acne-prone skin."),
        "coconut oil":         (.moderate, [.pores], "Highly comedogenic on facial skin despite being natural."),
        "cocos nucifera oil":  (.moderate, [.pores], "INCI coconut oil; may clog facial pores on oily/acne-prone skin."),

        // LIMITED RISK
        "phenoxyethanol":      (.limited, [.irritant], "Common paraben alternative; mild irritant risk above 1% concentration."),
        "disodium edta":       (.limited, [.irritant], "Chelating stabilizer; mildly enhances penetration."),

        // BENEFICIAL HELPERS
        "glycerin":            (.none, [.helper], "Gold-standard humectant that draws hydration safely into the stratum corneum."),
        "ceramide np":         (.none, [.helper], "Skin-identical lipid that repairs and seals the moisture barrier."),
        "ceramide ap":         (.none, [.helper], "Barrier-restoring ceramide supporting elasticity."),
        "ceramide eop":        (.none, [.helper], "Essential structural ceramide for calm, resilient skin."),
        "ceramides":           (.none, [.helper], "Skin-identical barrier lipids."),
        "hyaluronic acid":     (.none, [.helper], "Binds up to 1,000x its weight in water for plumping hydration."),
        "sodium hyaluronate":  (.none, [.helper], "Low-molecular hyaluronic salt for deep surface hydration."),
        "niacinamide":         (.none, [.helper], "Vitamin B3 derivative that calms redness, balances oil, and strengthens barrier."),
        "panthenol":           (.none, [.helper], "Pro-Vitamin B5 soothing humectant."),
        "allantoin":           (.none, [.helper], "Botanical soothing agent that reduces irritation."),
        "squalane":            (.none, [.helper], "Weightless non-comedogenic biomimetic emollient."),
        "centella asiatica":   (.none, [.helper], "Cica botanical extract clinically known to calm redness and repair barrier."),
        "tocopherol":          (.none, [.helper], "Antioxidant Vitamin E protecting lipids from oxidative stress."),
    ]

    static func evaluateIngredient(_ rawName: String) -> CosmeticIngredientFact {
        let lower = rawName.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        // Sort longest keys first so "ceramide np" beats shorter substrings cleanly
        for key in knownIngredients.keys.sorted(by: { $0.count > $1.count }) {
            if lower.contains(key), let entry = knownIngredients[key] {
                return CosmeticIngredientFact(
                    name: rawName,
                    risk: entry.risk,
                    concerns: entry.concerns,
                    explanation: entry.explanation
                )
            }
        }
        return CosmeticIngredientFact(name: rawName, risk: .none, concerns: [])
    }

    static func extractIngredients(from text: String?) -> [CosmeticIngredientFact] {
        guard let raw = text?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return []
        }
        return raw
            .components(separatedBy: CharacterSet(charactersIn: ",;•\n"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .map { evaluateIngredient($0) }
    }
}
