library;

import '../models/product_facts.dart';

class CosmeticDatabase {
  static const Map<String, ({RiskLevel risk, Set<SkinConcern> concerns})> _knownIngredients = {
    // ── HIGH RISK / HORMONE CONCERNS ──
    'isobutylparaben': (risk: RiskLevel.high, concerns: {SkinConcern.hormones}),
    'isopropylparaben': (risk: RiskLevel.high, concerns: {SkinConcern.hormones}),
    'butylparaben': (risk: RiskLevel.high, concerns: {SkinConcern.hormones}),
    'propylparaben': (risk: RiskLevel.high, concerns: {SkinConcern.hormones}),
    'oxybenzone': (risk: RiskLevel.high, concerns: {SkinConcern.hormones}),
    'benzophenone-3': (risk: RiskLevel.high, concerns: {SkinConcern.hormones}),
    'octinoxate': (risk: RiskLevel.high, concerns: {SkinConcern.hormones}),
    'dmdm hydantoin': (risk: RiskLevel.high, concerns: {SkinConcern.irritant}),
    'diazolidinyl urea': (risk: RiskLevel.high, concerns: {SkinConcern.irritant}),
    'imidazolidinyl urea': (risk: RiskLevel.high, concerns: {SkinConcern.irritant}),
    'quaternium-15': (risk: RiskLevel.high, concerns: {SkinConcern.irritant}),
    'methylisothiazolinone': (risk: RiskLevel.high, concerns: {SkinConcern.irritant}),
    'methylchloroisothiazolinone': (risk: RiskLevel.high, concerns: {SkinConcern.irritant}),
    'sodium lauryl sulfate': (risk: RiskLevel.high, concerns: {SkinConcern.irritant}),

    // ── MODERATE RISK / IRRITANTS / ALLERGENS / PORES ──
    'fragrance': (risk: RiskLevel.moderate, concerns: {SkinConcern.fragrance}),
    'parfum': (risk: RiskLevel.moderate, concerns: {SkinConcern.fragrance}),
    'linalool': (risk: RiskLevel.moderate, concerns: {SkinConcern.fragrance}),
    'limonene': (risk: RiskLevel.moderate, concerns: {SkinConcern.fragrance}),
    'citronellol': (risk: RiskLevel.moderate, concerns: {SkinConcern.fragrance}),
    'geraniol': (risk: RiskLevel.moderate, concerns: {SkinConcern.fragrance}),
    'eugenol': (risk: RiskLevel.moderate, concerns: {SkinConcern.fragrance}),
    'phenoxyethanol': (risk: RiskLevel.limited, concerns: {SkinConcern.irritant}),
    'bht': (risk: RiskLevel.moderate, concerns: {SkinConcern.hormones}),
    'bha': (risk: RiskLevel.high, concerns: {SkinConcern.hormones}),
    'disodium edta': (risk: RiskLevel.limited, concerns: {SkinConcern.irritant}),
    'alcohol denat': (risk: RiskLevel.moderate, concerns: {SkinConcern.irritant}),
    'denatured alcohol': (risk: RiskLevel.moderate, concerns: {SkinConcern.irritant}),
    'isopropyl myristate': (risk: RiskLevel.moderate, concerns: {SkinConcern.pores}),
    'isopropyl palmitate': (risk: RiskLevel.moderate, concerns: {SkinConcern.pores}),
    'coconut oil': (risk: RiskLevel.moderate, concerns: {SkinConcern.pores}),
    'cocos nucifera oil': (risk: RiskLevel.moderate, concerns: {SkinConcern.pores}),

    // ── BENEFICIAL HELPERS ──
    'glycerin': (risk: RiskLevel.none, concerns: {SkinConcern.helper}),
    'ceramide np': (risk: RiskLevel.none, concerns: {SkinConcern.helper}),
    'ceramide ap': (risk: RiskLevel.none, concerns: {SkinConcern.helper}),
    'ceramide eop': (risk: RiskLevel.none, concerns: {SkinConcern.helper}),
    'ceramides': (risk: RiskLevel.none, concerns: {SkinConcern.helper}),
    'hyaluronic acid': (risk: RiskLevel.none, concerns: {SkinConcern.helper}),
    'sodium hyaluronate': (risk: RiskLevel.none, concerns: {SkinConcern.helper}),
    'niacinamide': (risk: RiskLevel.none, concerns: {SkinConcern.helper}),
    'panthenol': (risk: RiskLevel.none, concerns: {SkinConcern.helper}),
    'allantoin': (risk: RiskLevel.none, concerns: {SkinConcern.helper}),
    'squalane': (risk: RiskLevel.none, concerns: {SkinConcern.helper}),
    'centella asiatica': (risk: RiskLevel.none, concerns: {SkinConcern.helper}),
    'tocopherol': (risk: RiskLevel.none, concerns: {SkinConcern.helper}),
  };

  static CosmeticIngredientFact evaluateIngredient(String rawName) {
    final lower = rawName.toLowerCase().trim();
    for (final entry in _knownIngredients.entries) {
      if (lower.contains(entry.key)) {
        return CosmeticIngredientFact(
          name: rawName,
          risk: entry.value.risk,
          concerns: entry.value.concerns,
        );
      }
    }
    return CosmeticIngredientFact(
      name: rawName,
      risk: RiskLevel.none,
      concerns: const {},
    );
  }
}
