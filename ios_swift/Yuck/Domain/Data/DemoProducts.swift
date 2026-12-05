import Foundation

enum DemoProducts {
    /// Interactive onboarding demo — Poor ultra-processed snack (22/100) vs Clean Swap (90/100)
    static let demoPoorSnackFacts = ProductFacts(
        barcode: "0028400090896",
        name: "Nacho Cheese Tortilla Chips",
        brand: "Conventional Snack Co.",
        category: .food,
        nutrition: NutritionPer100(
            kcal: 500, carbsG: 57, sugarG: 3.5, fatG: 26, satFatG: 3.6, saltG: 1.8, fiberG: 3.6, proteinG: 7.1
        ),
        servingSizeG: 28,
        ingredientsText: "Corn, Vegetable Oil (Corn, Canola, and/or Sunflower Oil), Maltodextrin, Salt, Monosodium Glutamate (E621), Red 40 (E129), Yellow 6 (E110), Yellow 5 (E102), Artificial Flavor.",
        additives: [
            AdditiveFact(code: "E129", name: "Red 40 (Allura Red)", risk: .high, explanation: AdditiveDatabase.getMetadata(for: "e129")?.concern),
            AdditiveFact(code: "E110", name: "Yellow 6 (Sunset Yellow)", risk: .high, explanation: AdditiveDatabase.getMetadata(for: "e110")?.concern),
            AdditiveFact(code: "E621", name: "Monosodium glutamate", risk: .moderate, explanation: AdditiveDatabase.getMetadata(for: "e621")?.concern),
        ],
        novaGroup: 4,
        isOrganic: false,
        sources: ["database": .database]
    )

    static let demoCleanSwapFacts = ProductFacts(
        barcode: "0850004201122",
        name: "Sea Salt Tortilla Chips (Avocado Oil)",
        brand: "Siete",
        category: .food,
        nutrition: NutritionPer100(
            kcal: 460, carbsG: 61, sugarG: 0.5, fatG: 21, satFatG: 2.5, saltG: 0.7, fiberG: 7.0, proteinG: 5.0
        ),
        servingSizeG: 28,
        ingredientsText: "Cassava Flour, Avocado Oil, Coconut Flour, Chia Seed, Sea Salt.",
        additives: [],
        novaGroup: 2,
        isOrganic: true,
        sources: ["database": .database]
    )

    static let demoCosmeticFacts = ProductFacts(
        barcode: "3606000537750",
        name: "Toleriane Double Repair Face Moisturizer",
        brand: "La Roche-Posay",
        category: .cosmetic,
        ingredientsText: "Aqua, Glycerin, Niacinamide, Ceramide NP, Panthenol, Tocopherol, Squalane",
        cosmeticIngredients: CosmeticDatabase.extractIngredients(from: "Aqua, Glycerin, Niacinamide, Ceramide NP, Panthenol, Tocopherol, Squalane"),
        sources: ["database": .database]
    )

    static let demoPoorCosmeticFacts = ProductFacts(
        barcode: "0305730150425",
        name: "Scented Radiance Body Lotion",
        brand: "Conventional Glow",
        category: .cosmetic,
        ingredientsText: "Aqua, Glycerin, Fragrance (Parfum), Propylparaben, Butylparaben, Alcohol Denat, Sodium Lauryl Sulfate",
        cosmeticIngredients: CosmeticDatabase.extractIngredients(from: "Aqua, Glycerin, Fragrance (Parfum), Propylparaben, Butylparaben, Alcohol Denat, Sodium Lauryl Sulfate"),
        sources: ["database": .database]
    )
}
