import '../models/product_verdict.dart';

class VerifiedSwapItem {
  final String name;
  final String brand;
  final int score;
  final String categoryKey;
  final String reason;
  final List<String> cleanHighlights;

  const VerifiedSwapItem({
    required this.name,
    required this.brand,
    required this.score,
    required this.categoryKey,
    required this.reason,
    required this.cleanHighlights,
  });

  Alternative toAlternative() => Alternative(
        name: name,
        brand: brand,
        score: score,
        verdict: Verdict.excellent,
        reason: reason,
      );
}

/// Truthful, zero-fabrication clean swaps catalog.
/// Only real, commercially available, clean-label products sold in stores.
class VerifiedSwapsDatabase {
  static const List<VerifiedSwapItem> allSwaps = [
    // ── Colas & Sodas ──
    VerifiedSwapItem(
      name: 'Sparkling Water (Real Squeezed Fruit)',
      brand: 'Spindrift',
      score: 100,
      categoryKey: 'soda',
      reason: '0g added sugar, no artificial sweeteners or caramel coloring.',
      cleanHighlights: ['0g added sugar', 'Real fruit only', 'No artificial dyes'],
    ),
    VerifiedSwapItem(
      name: 'Vintage Cola Prebiotic Soda',
      brand: 'Olipop',
      score: 88,
      categoryKey: 'soda',
      reason: '9g dietary fiber, only 2g natural sugar, prebiotic plant extracts.',
      cleanHighlights: ['9g dietary fiber', 'Only 2g sugar', 'Microbiome support'],
    ),
    VerifiedSwapItem(
      name: 'Classic Cola Prebiotic Soda',
      brand: 'Poppi',
      score: 85,
      categoryKey: 'soda',
      reason: 'Apple cider vinegar base with 5g total sugar and zero fake sweeteners.',
      cleanHighlights: ['5g total sugar', 'Apple cider vinegar', 'Clean ingredients'],
    ),
    VerifiedSwapItem(
      name: 'Zero Calorie Natural Cola',
      brand: 'Zevia',
      score: 82,
      categoryKey: 'soda',
      reason: 'Naturally sweetened with stevia leaf, zero sugar, zero calories.',
      cleanHighlights: ['0 calories', 'Stevia sweetened', 'No caramel IV'],
    ),

    // ── Peanut & Nut Butters ──
    VerifiedSwapItem(
      name: 'Old Fashioned All-Natural Peanut Butter',
      brand: "Laura Scudder's",
      score: 95,
      categoryKey: 'nut_butter',
      reason: 'Only 2 ingredients: roasted peanuts and sea salt. Zero hydrogenated oils.',
      cleanHighlights: ['Zero seed oils', 'No added sugar', 'Peanuts & salt only'],
    ),
    VerifiedSwapItem(
      name: 'Natural Creamy Peanut Butter',
      brand: "Smucker's Natural",
      score: 94,
      categoryKey: 'nut_butter',
      reason: 'Just peanuts and salt. No palm oil, mono-glycerides, or trans fat.',
      cleanHighlights: ['100% natural', 'No palm oil', '8g protein per serving'],
    ),
    VerifiedSwapItem(
      name: 'Single-Ingredient Peanut Butter',
      brand: "Crazy Richard's",
      score: 98,
      categoryKey: 'nut_butter',
      reason: '100% peanuts. Zero salt, zero sugar, zero industrial oils.',
      cleanHighlights: ['Single ingredient', 'No added oils', 'Whole food'],
    ),

    // ── Chocolates & Candy ──
    VerifiedSwapItem(
      name: 'Simple Dark Chocolate (70% Cacao)',
      brand: 'Hu Kitchen',
      score: 92,
      categoryKey: 'chocolate',
      reason: 'Organic cacao, coconut sugar, and cocoa butter. No soy lecithin or refined sugar.',
      cleanHighlights: ['No soy lecithin', 'No refined sugar', 'Organic cacao'],
    ),
    VerifiedSwapItem(
      name: 'Classic Dark Blackout (85% Cacao)',
      brand: 'Alter Eco',
      score: 95,
      categoryKey: 'chocolate',
      reason: '85% pure dark chocolate with 4g sugar total. Certified organic and fair-trade.',
      cleanHighlights: ['4g sugar per serving', 'High polyphenols', 'Organic'],
    ),
    VerifiedSwapItem(
      name: 'Dark Chocolate Peanut Butter Cups',
      brand: 'Unreal',
      score: 86,
      categoryKey: 'chocolate',
      reason: '36% less sugar than Reese\'s, certified non-GMO, fair trade chocolate.',
      cleanHighlights: ['5g sugar total', 'Non-GMO', 'No artificial colors'],
    ),

    // ── Chips, Crisps & Crackers ──
    VerifiedSwapItem(
      name: 'Sea Salt Tortilla Chips (Avocado Oil)',
      brand: 'Siete',
      score: 90,
      categoryKey: 'chips',
      reason: 'Cooked in 100% pure avocado oil instead of inflammatory canola or soybean oil.',
      cleanHighlights: ['100% avocado oil', 'Grain-free', 'Zero seed oils'],
    ),
    VerifiedSwapItem(
      name: 'Seed-Oil-Free Traditional Corn Chips',
      brand: 'Masa',
      score: 92,
      categoryKey: 'chips',
      reason: 'Fried in 100% grass-fed beef tallow or avocado oil. No industrial seed oils.',
      cleanHighlights: ['Zero seed oils', 'Organic corn', 'Cooked in tallow/avocado'],
    ),
    VerifiedSwapItem(
      name: 'Sweet Potato Chips (Coconut Oil)',
      brand: "Jackson's",
      score: 89,
      categoryKey: 'chips',
      reason: 'Heirloom sweet potatoes kettle-cooked in low-inflammatory coconut oil.',
      cleanHighlights: ['Coconut oil cooked', 'Non-GMO', 'Rich in Vitamin A'],
    ),
    VerifiedSwapItem(
      name: 'Almond Flour Sea Salt Crackers',
      brand: 'Simple Mills',
      score: 91,
      categoryKey: 'chips',
      reason: 'Nut and seed blend flour. No bleached wheat flour or preservatives.',
      cleanHighlights: ['Almond flour base', 'Grain free', 'Clean label'],
    ),

    // ── Cookies & Sweets ──
    VerifiedSwapItem(
      name: 'Crunchy Chocolate Chip Cookies',
      brand: 'Simple Mills',
      score: 85,
      categoryKey: 'cookies',
      reason: 'Nut flour blend, coconut oil, and coconut sugar. No high-fructose corn syrup.',
      cleanHighlights: ['No refined flour', 'Coconut oil', 'Low glycemic'],
    ),
    VerifiedSwapItem(
      name: 'Clean Chocolate Chunk Pre-Cut Dough',
      brand: "Sweet Loren's",
      score: 84,
      categoryKey: 'cookies',
      reason: 'Gluten-free, plant-based, non-GMO with real chocolate chunks.',
      cleanHighlights: ['Gluten free', 'Non-GMO', 'Real chocolate'],
    ),

    // ── Cooking Oils ──
    VerifiedSwapItem(
      name: '100% Pure Avocado Oil (High Heat)',
      brand: 'Chosen Foods',
      score: 100,
      categoryKey: 'oil',
      reason: 'Pure cold-pressed avocado oil with 500°F smoke point. Zero chemical solvents.',
      cleanHighlights: ['Zero hexane solvent', 'High smoke point', 'Heart-healthy monounsaturated fats'],
    ),
    VerifiedSwapItem(
      name: 'Organic Extra Virgin Olive Oil',
      brand: 'Kirkland Signature',
      score: 100,
      categoryKey: 'oil',
      reason: 'Single-source cold-pressed EVOO rich in polyphenol antioxidants.',
      cleanHighlights: ['Cold-pressed', 'Rich in antioxidants', 'Unrefined'],
    ),

    // ── Energy Drinks ──
    VerifiedSwapItem(
      name: 'Sparkling Organic Yerba Mate',
      brand: 'Clean Cause',
      score: 88,
      categoryKey: 'energy_drink',
      reason: '160mg natural caffeine from organic Yerba Mate. No artificial sweeteners.',
      cleanHighlights: ['Natural caffeine', 'Organic', 'No taurine or Red 40'],
    ),
    VerifiedSwapItem(
      name: 'Organic Traditional Mate Can',
      brand: 'Guayakí',
      score: 86,
      categoryKey: 'energy_drink',
      reason: 'Natural plant energy with beneficial theobromine and polyphenols.',
      cleanHighlights: ['Plant-based energy', 'Organic herbs', 'Clean stimulant'],
    ),
  ];

  /// Finds verified clean swaps for a given product name, category, or ingredients.
  static List<VerifiedSwapItem> findSwapsFor(String productName, {String? category}) {
    final lower = productName.toLowerCase();

    String detectedKey;
    if (RegExp(r'\b(chocolate|cacao|cocoa|kitkat|snickers|candy|reese)\b', caseSensitive: false).hasMatch(lower)) {
      detectedKey = 'chocolate';
    } else if (RegExp(r'\b(cola|coke|pepsi|sprite|fanta|soda)\b', caseSensitive: false).hasMatch(lower)) {
      detectedKey = 'soda';
    } else if (RegExp(r'\b(peanut|butter|spread|jif|skippy|nutella|almond butter)\b', caseSensitive: false).hasMatch(lower)) {
      detectedKey = 'nut_butter';
    } else if (RegExp(r'\b(cookie|oreo|biscuit|wafer)\b', caseSensitive: false).hasMatch(lower)) {
      detectedKey = 'cookies';
    } else if (RegExp(r'\b(chip|chips|dorito|cheeto|lays|cracker|crisp|crisps|pretzel)\b', caseSensitive: false).hasMatch(lower)) {
      detectedKey = 'chips';
    } else if (RegExp(r'\b(oil|canola|vegetable oil|crisco|margarine)\b', caseSensitive: false).hasMatch(lower)) {
      detectedKey = 'oil';
    } else if (RegExp(r'\b(redbull|red bull|monster|energy drink)\b', caseSensitive: false).hasMatch(lower)) {
      detectedKey = 'energy_drink';
    } else if (lower.contains('drink') || lower.contains('beverage') || lower.contains('tea') || lower.contains('juice')) {
      detectedKey = 'soda';
    } else {
      detectedKey = 'chips';
    }

    final matched = allSwaps.where((s) => s.categoryKey == detectedKey).toList();
    if (matched.isNotEmpty) return matched;
    return allSwaps.take(3).toList();
  }
}
