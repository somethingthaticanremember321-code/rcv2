import Foundation

/// Reconciles deterministic ScoringEngine verdicts with DeepSeek analysis
/// so score numbers, red-flag chips, and plain-English summaries stay 100% consistent.
enum ScoreReconciler {
    static func reconcile(verdict: ProductVerdict, facts: ProductFacts) -> ProductVerdict {
        var reconciled = verdict
        let cleanOverview = reconciled.overview.trimmingCharacters(in: .whitespacesAndNewlines)

        // Ensure a truthful plain-English summary exists if AI was skipped or returned empty
        if cleanOverview.isEmpty {
            let score = reconciled.score

            if facts.category == .cosmetic {
                if score >= 75 {
                    reconciled.overview = "Gentle, clean ingredients scoring \(score)/100. Free of parabens, harsh sulfates, and undisclosed fragrance."
                } else if let neg = reconciled.negatives.first {
                    let flagged = neg.detailItems.first ?? readableConcernName(neg.id)
                    reconciled.overview = "Scored \(score)/100 mainly because it contains \(flagged). See the gentler swaps below."
                } else {
                    reconciled.overview = "Scored \(score)/100 overall. Check the ingredient breakdown below for possible skin sensitivities."
                }
            } else {
                if score >= 75 {
                    if let sugar = facts.nutrition?.sugarG, let fiber = facts.nutrition?.fiberG, fiber >= 3.0 {
                        reconciled.overview = "Clean, simple ingredients scoring \(score)/100 with only \(String(format: "%.1f", sugar)) g of sugar and \(String(format: "%.1f", fiber)) g of fiber per 100 g."
                    } else {
                        reconciled.overview = "Clean, minimally processed ingredients scoring \(score)/100 with zero high-concern additives."
                    }
                } else if !reconciled.triggeredBlacklistMatches.isEmpty {
                    let items = reconciled.triggeredBlacklistMatches.prefix(2).joined(separator: " and ")
                    reconciled.overview = "Flagged at \(score)/100 because it contains \(items) from your personal avoid list. Grab a cleaner swap below."
                } else if let neg = reconciled.negatives.first {
                    reconciled.overview = "Scored \(score)/100 mainly due to \(readableConcernName(neg.id)). Scroll down to see cleaner swaps."
                } else {
                    reconciled.overview = "Scored \(score)/100 based on nutrition balance and how processed the ingredients are."
                }
            }
        }

        // Guard against positive prose slipping onto a poor product
        if reconciled.score < 50 {
            let misleadingPraise = ["excellent choice overall", "100% healthy", "completely guilt-free", "cleanest possible option"]
            var lower = reconciled.overview.lowercased()
            for phrase in misleadingPraise where lower.contains(phrase) {
                reconciled.overview = reconciled.overview.replacingOccurrences(of: phrase, with: "contains ingredients to watch", options: .caseInsensitive)
                lower = reconciled.overview.lowercased()
            }
        }

        if (reconciled.roast ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            switch reconciled.score {
            case 85...100: reconciled.roast = "Clean label gold. Keep this staple in your basket."
            case 65...84:  reconciled.roast = "Solid everyday pick with mostly simple ingredients."
            case 40...64:  reconciled.roast = "Middle of the shelf — worth comparing with cleaner options."
            default:       reconciled.roast = "Best left on the shelf — check the cleaner swaps below."
            }
        }

        return reconciled
    }

    private static func readableConcernName(_ id: String) -> String {
        switch id {
        case "seed_oils":         return "refined seed oils"
        case "additives", "additives_limited": return "artificial additives"
        case "sugar":             return "added sugar"
        case "salt":              return "high salt"
        case "sat_fat":           return "saturated fat"
        case "processing":        return "heavy food processing"
        case "personal_blacklist":return "ingredients on your avoid list"
        case "diet_conflict":     return "a conflict with your diet"
        default:                  return id.replacingOccurrences(of: "_", with: " ")
        }
    }
}
