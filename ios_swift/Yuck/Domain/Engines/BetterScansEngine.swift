import Foundation

/// Signature Better-Scans Engine:
/// 1. Infers consistent shopping category buckets (Snacks, Drinks, Breakfast, Pantry, Dairy, Skincare, Haircare, Body).
/// 2. Builds Upgrade Checklist pairs (<50 poor scans paired with 80+ clean swaps).
/// 3. Computes Category Best-Scan Winner Ladders so users see WHICH scans are better.
/// 4. Computes holistic Pantry Grade (A+..F) rewarding both clean scans and completed upgrades.
enum BetterScansEngine {
    static func inferCategoryBucket(name: String, isCosmetic: Bool, factsCategory: ProductCategory) -> String {
        let lower = name.lowercased()
        if isCosmetic || factsCategory == .cosmetic {
            if ["shampoo", "conditioner", "hair", "scalp"].contains(where: { lower.contains($0) }) {
                return "Haircare"
            }
            if ["body", "soap", "deodorant", "lotion", "wash", "perfume"].contains(where: { lower.contains($0) }) {
                return "Body"
            }
            return "Skincare"
        }
        if factsCategory == .beverage || ["cola", "coke", "pepsi", "soda", "juice", "water", "tea", "coffee", "drink", "energy"].contains(where: { lower.contains($0) }) {
            return "Drinks"
        }
        if ["chip", "crisp", "tortilla", "cracker", "cookie", "chocolate", "candy", "bar", "snack", "popcorn", "pretzel", "nut"].contains(where: { lower.contains($0) }) {
            return "Snacks"
        }
        if ["cereal", "oat", "granola", "bread", "toast", "pancake", "breakfast", "waffle"].contains(where: { lower.contains($0) }) {
            return "Breakfast"
        }
        if ["milk", "yogurt", "yoghurt", "cheese", "butter", "kefir", "cream"].contains(where: { lower.contains($0) }) {
            return "Dairy"
        }
        return "Pantry"
    }

    static func artwork(forCategoryBucket bucket: String) -> String {
        switch bucket {
        case "Snacks":    return "art_cat_snacks"
        case "Drinks":    return "art_cat_drinks"
        case "Breakfast": return "art_cat_breakfast"
        case "Skincare":  return "art_cat_skincare"
        case "Haircare":  return "art_cat_haircare"
        case "Body":      return "art_cat_bodycare"
        case "Dairy":     return "art_cat_dairy"
        default:          return "art_cat_pantry"
        }
    }

    static func productArtwork(name: String, bucket: String, isCosmetic: Bool) -> String {
        let inferred = inferCategoryBucket(
            name: name,
            isCosmetic: isCosmetic,
            factsCategory: isCosmetic ? .cosmetic : .food
        )
        let resolvedBucket = bucket.isEmpty || bucket == "Pantry" ? inferred : bucket
        return artwork(forCategoryBucket: resolvedBucket)
    }

    static func buildSuggestedUpgrade(
        poorScanId: UUID,
        productName: String,
        brand: String,
        score: Int,
        categoryBucket: String,
        isCosmetic: Bool,
        alternatives: [Alternative]
    ) -> UpgradeChecklistItem? {
        guard score < 50 else { return nil }
        let cleanCandidate = alternatives.first { $0.score >= 75 }
            ?? VerifiedSwapsDatabase.findSwaps(for: productName, isCosmetic: isCosmetic).first?.toAlternative()

        guard let swap = cleanCandidate else { return nil }
        let targetScore = max(82, swap.score)
        return UpgradeChecklistItem(
            poorScanId: poorScanId,
            poorProductName: productName,
            poorBrand: brand,
            poorScore: score,
            cleanSwapName: swap.name,
            cleanSwapBrand: swap.brand,
            cleanSwapScore: targetScore,
            swapReason: swap.reason ?? "Cleaner ingredients with +\(targetScore - score) pts better health profile.",
            categoryBucket: categoryBucket,
            isCompleted: false
        )
    }

    /// Groups scans by category bucket, sorted best-to-worst, and flags the #1 Best Scan Winner.
    static func buildCategoryLadders(from scans: [ScanSnapshot]) -> [CategoryLadder] {
        guard !scans.isEmpty else { return [] }
        let grouped = Dictionary(grouping: scans, by: \.categoryBucket)
        var ladders: [CategoryLadder] = []

        for (bucket, items) in grouped {
            // Deduplicate by productName keeping latest highest score
            var uniqueByName: [String: ScanSnapshot] = [:]
            for item in items {
                let key = item.productName.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
                if let existing = uniqueByName[key] {
                    if item.scannedAt > existing.scannedAt {
                        uniqueByName[key] = item
                    }
                } else {
                    uniqueByName[key] = item
                }
            }
            let sorted = uniqueByName.values.sorted {
                if $0.score != $1.score { return $0.score > $1.score }
                return $0.scannedAt > $1.scannedAt
            }
            guard let top = sorted.first else { continue }
            let entries = sorted.enumerated().map { idx, snap in
                RankedCategoryEntry(
                    id: snap.id,
                    productName: snap.productName,
                    brand: snap.brand,
                    score: snap.score,
                    pointsBehindBest: max(0, top.score - snap.score),
                    isBestInCategory: idx == 0
                )
            }
            guard let bestEntry = entries.first else { continue }
            ladders.append(
                CategoryLadder(
                    categoryBucket: bucket,
                    artworkName: artwork(forCategoryBucket: bucket),
                    bestScan: bestEntry,
                    rankedEntries: entries
                )
            )
        }

        // Prioritize categories with 2+ products first (direct comparisons), then highest item count
        return ladders.sorted {
            if ($0.rankedEntries.count >= 2) != ($1.rankedEntries.count >= 2) {
                return $0.rankedEntries.count >= 2
            }
            if $0.rankedEntries.count != $1.rankedEntries.count {
                return $0.rankedEntries.count > $1.rankedEntries.count
            }
            return $0.categoryBucket < $1.categoryBucket
        }
    }

    static func computePantryGrade(
        scans: [ScanSnapshot],
        completedUpgrades: Int,
        pendingUpgrades: Int,
        pointsGained: Int
    ) -> PantryGradeSummary {
        guard !scans.isEmpty else {
            return PantryGradeSummary(
                letterGrade: "—",
                averageScore: 0,
                cleanRatio: 0,
                completedUpgrades: completedUpgrades,
                pendingUpgrades: pendingUpgrades,
                totalPointsGained: pointsGained
            )
        }
        let avgRaw = Double(scans.map(\.score).reduce(0, +)) / Double(scans.count)
        let upgradeBonus = min(15.0, Double(completedUpgrades) * 3.5)
        let effectiveScore = min(100, Int((avgRaw + upgradeBonus).rounded()))
        let cleanCount = scans.filter { $0.score >= 70 }.count
        let cleanRatio = Double(cleanCount) / Double(scans.count)

        let letter: String
        switch effectiveScore {
        case 90...100: letter = "A+"
        case 82...89:  letter = "A"
        case 75...81:  letter = "B+"
        case 66...74:  letter = "B"
        case 54...65:  letter = "C"
        case 38...53:  letter = "D"
        default:       letter = "F"
        }

        return PantryGradeSummary(
            letterGrade: letter,
            averageScore: effectiveScore,
            cleanRatio: cleanRatio,
            completedUpgrades: completedUpgrades,
            pendingUpgrades: pendingUpgrades,
            totalPointsGained: pointsGained
        )
    }
}
