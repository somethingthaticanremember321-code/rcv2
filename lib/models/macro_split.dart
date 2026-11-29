library;

import 'product_facts.dart';

class MacroSplit {
  final double carbPct; // 0..1, share of total calories
  final double fatPct; // 0..1, share of total calories
  final double proteinPct; // 0..1, share of total calories
  final double sugarShareOfCarbs; // 0..1, fraction of carbs that is sugar
  final double satShareOfFat; // 0..1, fraction of fat that is saturated fat

  const MacroSplit._({
    required this.carbPct,
    required this.fatPct,
    required this.proteinPct,
    required this.sugarShareOfCarbs,
    required this.satShareOfFat,
  });

  /// Returns null unless carbs, fat AND protein are known — never guesses.
  static MacroSplit? from(NutritionPer100? n) {
    if (n == null || n.carbsG == null || n.fatG == null || n.proteinG == null) return null;
    final c = n.carbsG! * 4;
    final f = n.fatG! * 9;
    final p = n.proteinG! * 4;
    final total = c + f + p;
    if (total <= 0) return null;

    final carbPct = (c / total).clamp(0.0, 1.0);
    final fatPct = (f / total).clamp(0.0, 1.0);
    final proteinPct = (p / total).clamp(0.0, 1.0);

    final sugarShare = n.carbsG! > 0 ? ((n.sugarG ?? 0) / n.carbsG!).clamp(0.0, 1.0) : 0.0;
    final satShare = n.fatG! > 0 ? ((n.satFatG ?? 0) / n.fatG!).clamp(0.0, 1.0) : 0.0;

    return MacroSplit._(
      carbPct: carbPct,
      fatPct: fatPct,
      proteinPct: proteinPct,
      sugarShareOfCarbs: sugarShare,
      satShareOfFat: satShare,
    );
  }
}
