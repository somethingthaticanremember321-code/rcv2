import Foundation

struct VerifiedSwapItem: Sendable, Identifiable {
    var id: String { "\(brand)-\(name)" }
    let name: String
    let brand: String
    let score: Int
    let categoryKey: String
    let reason: String
    let cleanHighlights: [String]

    func toAlternative() -> Alternative {
        Alternative(
            name: name,
            brand: brand,
            score: score,
            verdict: .excellent,
            reason: reason,
            cleanHighlights: cleanHighlights
        )
    }
}

enum VerifiedSwapsDatabase {
    static let allSwaps: [VerifiedSwapItem] = [
        // Sodas & Drinks
        VerifiedSwapItem(name: "Sparkling Water (Real Squeezed Fruit)", brand: "Spindrift", score: 100, categoryKey: "soda", reason: "0g added sugar, real fruit juice only, zero caramel color.", cleanHighlights: ["0g added sugar", "Real fruit", "Zero dyes"]),
        VerifiedSwapItem(name: "Vintage Cola Prebiotic Soda", brand: "Olipop", score: 88, categoryKey: "soda", reason: "9g prebiotic fiber, 2g natural sugar, botanical extracts.", cleanHighlights: ["9g fiber", "2g sugar", "Gut-friendly"]),
        VerifiedSwapItem(name: "Classic Cola Prebiotic Soda", brand: "Poppi", score: 85, categoryKey: "soda", reason: "Apple cider vinegar base with 5g sugar and zero fake sweeteners.", cleanHighlights: ["5g sugar", "ACV base", "Clean label"]),

        // Nut Butters
        VerifiedSwapItem(name: "Single-Ingredient Peanut Butter", brand: "Crazy Richard's", score: 98, categoryKey: "nut_butter", reason: "100% roasted peanuts — zero palm oil, sugar, or hydrogenated fat.", cleanHighlights: ["Single ingredient", "Zero palm oil", "Whole food"]),
        VerifiedSwapItem(name: "Old Fashioned Natural Peanut Butter", brand: "Laura Scudder's", score: 95, categoryKey: "nut_butter", reason: "Only roasted peanuts and sea salt.", cleanHighlights: ["Zero seed oils", "No added sugar", "Clean label"]),

        // Chocolate
        VerifiedSwapItem(name: "Simple Dark Chocolate (70% Cacao)", brand: "Hu Kitchen", score: 92, categoryKey: "chocolate", reason: "Organic cacao & unrefined coconut sugar; zero soy lecithin or palm oil.", cleanHighlights: ["Zero lecithin", "Unrefined sugar", "Organic cacao"]),
        VerifiedSwapItem(name: "Classic Dark Blackout (85% Cacao)", brand: "Alter Eco", score: 95, categoryKey: "chocolate", reason: "85% organic fair-trade cacao rich in polyphenols.", cleanHighlights: ["High polyphenols", "4g sugar", "Organic"]),

        // Chips & Crackers
        VerifiedSwapItem(name: "Sea Salt Tortilla Chips (Avocado Oil)", brand: "Siete", score: 90, categoryKey: "chips", reason: "Cooked in 100% pure avocado oil instead of inflammatory canola/soybean oil.", cleanHighlights: ["100% avocado oil", "Zero seed oils", "Grain-free"]),
        VerifiedSwapItem(name: "Traditional Corn Chips (Tallow/Avocado)", brand: "Masa", score: 92, categoryKey: "chips", reason: "Organic corn cooked cleanly without industrial seed oils.", cleanHighlights: ["Seed-oil free", "Organic corn", "Clean fat"]),
        VerifiedSwapItem(name: "Almond Flour Sea Salt Crackers", brand: "Simple Mills", score: 91, categoryKey: "chips", reason: "Nut and seed blend flour with zero bleached wheat or BHT.", cleanHighlights: ["Almond flour", "Clean fats", "Whole ingredients"]),

        // Cookies & Breakfast
        VerifiedSwapItem(name: "Crunchy Chocolate Chip Cookies", brand: "Simple Mills", score: 85, categoryKey: "cookies", reason: "Almond flour & coconut oil without high-fructose corn syrup.", cleanHighlights: ["Coconut oil", "Clean carbs", "Zero HFCS"]),
        VerifiedSwapItem(name: "Clean Organic Oats & Chia Blend", brand: "Purely Elizabeth", score: 88, categoryKey: "breakfast", reason: "Organic ancient grains toasted in coconut oil, 5g sugar.", cleanHighlights: ["Coconut oil", "Organic grains", "Low glycemic"]),

        // Cooking Oils
        VerifiedSwapItem(name: "100% Pure Cold-Pressed Avocado Oil", brand: "Chosen Foods", score: 100, categoryKey: "oil", reason: "Pure expeller-pressed avocado oil with zero hexane solvents.", cleanHighlights: ["Zero seed oils", "500°F smoke point", "Pure fat"]),
        VerifiedSwapItem(name: "Organic Extra Virgin Olive Oil", brand: "Kirkland Signature", score: 100, categoryKey: "oil", reason: "Single-source cold-pressed EVOO rich in antioxidants.", cleanHighlights: ["Cold-pressed", "Unrefined", "Polyphenol rich"]),

        // Clean Skincare
        VerifiedSwapItem(name: "Toleriane Double Repair Moisturizer", brand: "La Roche-Posay", score: 90, categoryKey: "skincare", reason: "Fragrance-free prebiotic ceramide + niacinamide formula.", cleanHighlights: ["Fragrance-free", "Ceramides", "Non-comedogenic"]),
        VerifiedSwapItem(name: "100% Plant-Derived Squalane", brand: "The Ordinary", score: 96, categoryKey: "skincare", reason: "Single-ingredient weightless barrier moisturizer.", cleanHighlights: ["Single ingredient", "Zero irritants", "Pore-safe"]),
        VerifiedSwapItem(name: "Barrier+ Triple Lipid-Peptide Cream", brand: "Skinfix", score: 92, categoryKey: "skincare", reason: "Active biomimetic lipids, zero parabens or synthetic parfum.", cleanHighlights: ["Paraben-free", "Fragrance-free", "Barrier repair"]),
    ]

    static func findSwaps(for productName: String, isCosmetic: Bool = false) -> [VerifiedSwapItem] {
        if isCosmetic {
            return allSwaps.filter { $0.categoryKey == "skincare" }
        }
        let lower = productName.lowercased()
        let key: String
        if containsRegex(lower, #"\b(chocolate|cacao|cocoa|kitkat|snickers|candy|reese|nutella)\b"#) {
            key = "chocolate"
        } else if containsRegex(lower, #"\b(cola|coke|pepsi|sprite|fanta|soda|juice|drink|tea|beverage|monster|red bull)\b"#) {
            key = "soda"
        } else if containsRegex(lower, #"\b(peanut|butter|spread|jif|skippy|almond butter)\b"#) {
            key = "nut_butter"
        } else if containsRegex(lower, #"\b(cookie|oreo|biscuit|wafer|pastry)\b"#) {
            key = "cookies"
        } else if containsRegex(lower, #"\b(cereal|oat|granola|bar|breakfast|pancake)\b"#) {
            key = "breakfast"
        } else if containsRegex(lower, #"\b(oil|canola|soybean|vegetable oil|margarine|crisco)\b"#) {
            key = "oil"
        } else {
            key = "chips"
        }
        let matched = allSwaps.filter { $0.categoryKey == key }
        return matched.isEmpty ? Array(allSwaps.prefix(3)) : matched
    }

    private static func containsRegex(_ text: String, _ pattern: String) -> Bool {
        text.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }
}
