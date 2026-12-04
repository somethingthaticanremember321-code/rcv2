import Foundation

/// Reconciles deterministic ScoringEngine verdicts with DeepSeek editorial prose
/// so score numbers, red-flag chips, and overview prose never contradict each other.
enum ScoreReconciler {
    static func reconcile(verdict: ProductVerdict, facts: ProductFacts) -> ProductVerdict {
        var reconciled = verdict
        let cleanOverview = reconciled.overview.trimmingCharacters(in: .whitespacesAndNewlines)

        // Ensure a truthful deterministic editorial overview exists if AI failed or returned empty
        if cleanOverview.isEmpty {
            let score = reconciled.score
            let topNeg = reconciled.negatives.first
            let topPos = reconciled.positives.first

            if facts.category == .cosmetic {
                if score >= 75 {
                    reconciled.overview = "Clean botanical-friendly formulation scoring \(score)/100. Free of high-concern parabens, formaldehyde donors, and harsh barrier strippers."
                } else if let neg = topNeg {
                    reconciled.overview = "Scored \(score)/100 mainly due to \(neg.detailItems.first ?? neg.valueText). Consider switching to a fragrance-free, barrier-supportive alternative from our Better-Scans upgrades."
                } else {
                    reconciled.overview = "Moderate formulation scoring \(score)/100. Inspect sensitive skin triggers in the breakdown below."
                }
            } else {
                if score >= 75 {
                    reconciled.overview = "Clean nutritional profile scoring \(score)/100. \(topPos != nil ? "Strong upside in \(topPos!.id.replacingOccurrences(of: "_", with: " "))." : "Minimal processing and zero high-risk additives detected.")"
                } else if let neg = topNeg {
                    let capNote = reconciled.cappedBy != nil ? " Deterministic safety cap applied at \(reconciled.cappedBy!)/100." : ""
                    reconciled.overview = "Scored \(score)/100 due to elevated \(neg.id.replacingOccurrences(of: "_", with: " ")) (\(neg.valueText)).\(capNote) Swapping to a clean 80+ upgrade sharply reduces ultra-processed load."
                } else {
                    reconciled.overview = "Scored \(score)/100 based on macro balance, processing level, and ingredient verification."
                }
            }
        }

        // Guard against positive prose slipping onto a heavily capped/poor product
        if reconciled.score < 50 {
            let misleadingPraise = ["excellent choice overall", "100% healthy", "completely guilt-free", "cleanest possible option"]
            var lower = reconciled.overview.lowercased()
            for phrase in misleadingPraise where lower.contains(phrase) {
                reconciled.overview = reconciled.overview.replacingOccurrences(of: phrase, with: "contains flagged concerns", options: .caseInsensitive)
                lower = reconciled.overview.lowercased()
            }
        }

        // Default concise roast if AI failed
        if (reconciled.roast ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            switch reconciled.score {
            case 85...100: reconciled.roast = "Clean label gold. Keep this staple in your basket."
            case 65...84:  reconciled.roast = "Solid everyday pick with mostly clean ingredients."
            case 40...64:  reconciled.roast = "Middle of the shelf — check the flags before making it a habit."
            default:       reconciled.roast = "Hard pass on the daily list — grab the Clean Upgrade below."
            }
        }

        return reconciled
    }
}
