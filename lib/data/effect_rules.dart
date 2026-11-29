library;

import '../models/product_facts.dart';
import '../models/product_verdict.dart';

class BodyEffect {
  final String key;
  final Level level; // bad, moderate, good
  final String icon;

  const BodyEffect({
    required this.key,
    required this.level,
    this.icon = 'info',
  });
}

class EffectRules {
  /// Evaluates product facts and returns up to 3 body impact effects sorted by severity.
  static List<BodyEffect> evaluate(ProductFacts facts) {
    if (facts.category == ProductCategory.cosmetic) return const [];

    final effects = <BodyEffect>[];
    final n = facts.nutrition;
    final isBeverage = facts.category == ProductCategory.beverage;

    if (n != null) {
      // Sugar spike / Steady energy
      final sugarThreshold = isBeverage ? 6.0 : 22.5;
      if (n.sugarG != null && n.sugarG! > sugarThreshold) {
        effects.add(const BodyEffect(
          key: 'effect_sugar_spike',
          level: Level.bad,
          icon: 'lightning',
        ));
      } else if (n.sugarG != null && n.sugarG! <= 5.0 && n.fiberG != null && n.fiberG! >= 3.0) {
        effects.add(const BodyEffect(
          key: 'effect_steady_energy',
          level: Level.good,
          icon: 'batteryCharging',
        ));
      }

      // Saturated fat
      if (n.satFatG != null && n.satFatG! > 5.0) {
        effects.add(const BodyEffect(
          key: 'effect_sat_fat',
          level: Level.moderate,
          icon: 'drop',
        ));
      }

      // Salt
      if (n.saltG != null && n.saltG! > 1.5) {
        effects.add(const BodyEffect(
          key: 'effect_salt',
          level: Level.bad,
          icon: 'grain',
        ));
      }

      // Protein satiety
      if (n.proteinG != null && n.proteinG! >= 8.0) {
        effects.add(const BodyEffect(
          key: 'effect_protein',
          level: Level.good,
          icon: 'barbell',
        ));
      }
    }

    // Emulsifier check (E466 CMC, E433 Polysorbate 80)
    final hasEmulsifierConcern = facts.additives.any((a) {
      final code = a.code.toUpperCase().replaceAll(' ', '');
      return code == 'E466' || code == 'E433';
    });
    if (hasEmulsifierConcern) {
      effects.add(const BodyEffect(
        key: 'effect_emulsifier_gut',
        level: Level.moderate,
        icon: 'warning',
      ));
    }

    // NOVA 4 check (only if verified database or label source)
    final isNova4 = facts.novaGroup == 4 &&
        facts.sources.values.any((s) => s == FactSource.database || s == FactSource.label);
    if (isNova4) {
      effects.add(const BodyEffect(
        key: 'effect_ultra_processed',
        level: Level.moderate,
        icon: 'factory',
      ));
    }

    // Sort by severity: bad first, then moderate, then good
    effects.sort((a, b) {
      int score(Level l) {
        switch (l) {
          case Level.bad:
            return 0;
          case Level.moderate:
            return 1;
          case Level.limited:
            return 2;
          case Level.good:
            return 3;
        }
      }
      return score(a.level).compareTo(score(b.level));
    });

    return effects.take(3).toList();
  }
}
