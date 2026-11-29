library;

/// Scoring constants and thresholds based on public standards (Nutri-Score & UK Traffic Light).
class ScoringThresholds {
  // ── Food thresholds per 100g ──
  static const double sugarLow = 5.0; // <= 5g is low / green
  static const double sugarHigh = 22.5; // > 22.5g is high / red

  static const double satFatLow = 1.5; // <= 1.5g is low / green
  static const double satFatHigh = 5.0; // > 5.0g is high / red

  static const double saltLow = 0.3; // <= 0.3g is low / green
  static const double saltHigh = 1.5; // > 1.5g is high / red

  static const double calLow = 160.0; // <= 160 kcal is low / green
  static const double calHigh = 360.0; // > 360 kcal is high / red

  // ── Positive nutrient thresholds per 100g ──
  static const double fiberGood = 1.5; // >= 1.5g is some fiber
  static const double fiberHigh = 3.0; // >= 3g is high fiber
  static const double proteinGood = 3.0; // >= 3g is some protein
  static const double proteinHigh = 8.0; // >= 8g is high protein

  // ── Beverage thresholds per 100ml ──
  static const double bevSugarLow = 2.0;
  static const double bevSugarHigh = 5.0; // > 5.0g per 100ml is high sugar for drinks (Coke is 10.6g)
  static const double bevSugarExtreme = 8.0; // Extreme liquid sugar load

  // ── Confectionery & Junk Food Extreme Thresholds ──
  static const double sugarExtreme = 35.0; // Candies, chocolates, syrups
  static const double satFatExtreme = 10.0; // Heavy palm oil, hydrogenated fats
}
