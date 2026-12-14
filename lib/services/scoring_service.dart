import 'dart:math';
import '../models/product_facts.dart';
import '../models/product_verdict.dart';
import '../data/additive_risk.dart';
import '../data/cosmetic_risk.dart';
import 'scoring_thresholds.dart';

/// Transparent, deterministic scoring engine adhering strictly to Yuka/Nutri-Score standards.
/// - scoreFood: 60 points Nutrition, 30 points Additives, 10 points Processing/Organic
/// - scoreCosmetic: Worst-ingredient risk driving formula
/// - computeScore: Legacy adapter for offline DB and OCR pipelines
class ScoringService {
  static final RegExp _seedOilRegex = RegExp(
    r'\b(canola|soybean|cottonseed|corn oil|rapeseed|safflower|sunflower|palm oil|palm kernel|vegetable oil|hydrogenated|partially hydrogenated)\b',
    caseSensitive: false,
  );

  static bool _detectSeedOils(String ingredients, String productName) {
    if (ingredients.isNotEmpty && _seedOilRegex.hasMatch(ingredients)) {
      return true;
    }
    return _seedOilRegex.hasMatch(productName);
  }

  // ─────────────────────────────────────────────────────────────
  // 1. Food Scoring (0..100)
  // ─────────────────────────────────────────────────────────────
  static ProductVerdict scoreFood(
    ProductFacts facts, {
    String? goal,
    String? diet,
  }) {
    // ── Special Case: Pure Water ──
    final nameLower = facts.name.toLowerCase();
    final isWater = (facts.category == ProductCategory.beverage ||
            nameLower.contains('water') ||
            nameLower.contains('ماء')) &&
        (facts.nutrition?.kcal == null || (facts.nutrition!.kcal! <= 5)) &&
        (facts.nutrition?.sugarG == null || (facts.nutrition!.sugarG! <= 0.1)) &&
        facts.additives.isEmpty;

    if (isWater) {
      return ProductVerdict(
        score: 100,
        verdict: Verdict.excellent,
        negatives: const [],
        positives: const [
          FactRowData(
            id: 'sugar',
            labelKey: 'row_sugar',
            descKey: 'desc_sugar_low',
            valueText: '0 g',
            level: Level.good,
            scalePosition: 0.0,
          ),
          FactRowData(
            id: 'additives',
            labelKey: 'row_additives',
            descKey: 'desc_no_additives',
            valueText: '0',
            level: Level.good,
            scalePosition: 0.0,
          ),
          FactRowData(
            id: 'calories',
            labelKey: 'row_calories',
            descKey: 'desc_calories_low',
            valueText: '0 kcal',
            level: Level.good,
            scalePosition: 0.0,
          ),
        ],
        overview: 'Pure water with zero calories, zero sugar, and no additives.',
        roast: 'The ultimate zero-sugar hydrate. Can’t go wrong here.',
        hasEstimates: false,
        isCosmetic: false,
      );
    }

    // ── Part A: Nutrition (60 points) ──
    double nutritionScore = 30.0; // default neutral if missing
    final nut = facts.nutrition;
    final isBev = facts.category == ProductCategory.beverage ||
        nameLower.contains('juice') ||
        nameLower.contains('soda') ||
        nameLower.contains('drink') ||
        nameLower.contains('cola') ||
        nameLower.contains('coke') ||
        nameLower.contains('pepsi') ||
        nameLower.contains('sprite') ||
        nameLower.contains('fanta') ||
        nameLower.contains('tea') ||
        nameLower.contains('beverage') ||
        nameLower.contains('gatorade') ||
        nameLower.contains('water');

    double badEnergy = 0.0;
    double badSugar = 0.0;
    double badSatFat = 0.0;
    double badSalt = 0.0;
    double goodFiber = 0.0;
    double goodProtein = 0.0;

    if (nut != null) {
      // Bad points per 100g (0..10 each)
      if (nut.kcal != null) {
        if (isBev) {
          badEnergy = nut.kcal! <= 0 ? 0.0 : ((nut.kcal! / 200.0) * 10.0).clamp(0.0, 10.0);
        } else {
          badEnergy = nut.kcal! <= 80 ? 0.0 : (((nut.kcal! - 80.0) / 720.0) * 10.0).clamp(0.0, 10.0);
        }
      }

      if (nut.sugarG != null) {
        if (isBev) {
          // Liquid sugar absorbs rapidly — steep penalty for sugary drinks
          badSugar = nut.sugarG! <= 0 ? 0.0 : ((nut.sugarG! / 6.0) * 10.0).clamp(0.0, 10.0);
        } else {
          badSugar = nut.sugarG! <= 4.5 ? 0.0 : (((nut.sugarG! - 4.5) / 40.5) * 10.0).clamp(0.0, 10.0);
        }
      }

      if (nut.satFatG != null) {
        badSatFat = nut.satFatG! <= 1.0 ? 0.0 : (((nut.satFatG! - 1.0) / 9.0) * 10.0).clamp(0.0, 10.0);
      }

      if (nut.saltG != null) {
        badSalt = nut.saltG! <= 0.2 ? 0.0 : (((nut.saltG! - 0.2) / 1.8) * 10.0).clamp(0.0, 10.0);
      }

      final totalBad = badEnergy + badSugar + badSatFat + badSalt;

      // Good points per 100g (0..5 each)
      if (nut.fiberG != null) {
        goodFiber = nut.fiberG! <= 0.9 ? 0.0 : (((nut.fiberG! - 0.9) / 3.8) * 5.0).clamp(0.0, 5.0);
      }

      if (nut.proteinG != null) {
        goodProtein = nut.proteinG! <= 1.6 ? 0.0 : (((nut.proteinG! - 1.6) / 6.4) * 5.0).clamp(0.0, 5.0);
      }

      final totalGood = goodFiber + goodProtein;

      // Nutri-Score mapping onto 0..60 scale
      nutritionScore = (60.0 * (1.0 - (totalBad - totalGood + 10.0) / 50.0)).clamp(0.0, 60.0);
    }

    // ── Part B: Additives (30 points) ──
    double additiveScore = 30.0;
    final hasHighAdditive = facts.additives.any((a) => a.risk == RiskLevel.high);
    final hasModAdditive = facts.additives.any((a) => a.risk == RiskLevel.moderate);
    final modCount = facts.additives.where((a) => a.risk == RiskLevel.moderate).length;
    final limCount = facts.additives.where((a) => a.risk == RiskLevel.limited).length;

    if (facts.additives.isEmpty) {
      // Ultra-processed foods with hidden additives/flavorings don't get free 30/30
      additiveScore = facts.novaGroup == 4 ? 18.0 : 30.0;
    } else if (hasHighAdditive) {
      additiveScore = 0.0;
    } else if (hasModAdditive) {
      additiveScore = (15.0 - (modCount - 1) * 3.0).clamp(5.0, 15.0);
    } else {
      final base = facts.novaGroup == 4 ? 15.0 : 30.0;
      additiveScore = (base - limCount * 3.0).clamp(facts.novaGroup == 4 ? 5.0 : 20.0, base);
    }

    // ── Part C: Processing and Organic (10 points) ──
    double processingScore = 5.0;
    if (facts.novaGroup == 1 || facts.novaGroup == 2) {
      processingScore = 10.0;
    } else if (facts.novaGroup == 3) {
      processingScore = 6.0;
    } else if (facts.novaGroup == 4) {
      processingScore = 0.0; // Ultra-processed receives 0 points
    }

    if (facts.isOrganic) {
      processingScore = (processingScore + 3.0).clamp(0.0, 10.0);
    }

    // ── Total Score & Fairness Caps ──
    final rawTotal = (nutritionScore + additiveScore + processingScore).round().clamp(0, 100);
    int finalScore = rawTotal;
    int? cappedBy;

    if (hasHighAdditive) {
      finalScore = min(finalScore, 49);
      cappedBy = 49;
    } else if (hasModAdditive) {
      finalScore = min(finalScore, 74);
      cappedBy = 74;
    }

    // Beverage sugar caps:
    final sugar = nut?.sugarG;
    final satFat = nut?.satFatG;

    if (isBev && sugar != null) {
      if (sugar > ScoringThresholds.bevSugarExtreme) {
        // Extreme sugar drinks (like Coca-Cola, Pepsi: > 8g/100ml)
        finalScore = min(finalScore, 14);
        cappedBy = cappedBy != null ? min(cappedBy, 14) : 14;
      } else if (sugar > ScoringThresholds.bevSugarHigh) {
        // High sugar drinks (> 5g/100ml)
        finalScore = min(finalScore, 24);
        cappedBy = cappedBy != null ? min(cappedBy, 24) : 24;
      } else if (sugar > ScoringThresholds.bevSugarLow) {
        // Moderate sugar drinks (> 2g/100ml)
        finalScore = min(finalScore, 49);
        cappedBy = cappedBy != null ? min(cappedBy, 49) : 49;
      }
    }

    // Confectionery & junk food caps (KitKat, chocolates, candies):
    final isUltraConfectionery = (sugar != null && sugar > ScoringThresholds.sugarExtreme) ||
        (sugar != null && satFat != null && sugar > 25.0 && satFat > 7.0);
    if (isUltraConfectionery) {
      // Hard cap extreme confectionery (KitKat, chocolate bars, sweet pastries) to Red / Bad
      finalScore = min(finalScore, 24);
      cappedBy = cappedBy != null ? min(cappedBy, 24) : 24;
    } else if (sugar != null && sugar > ScoringThresholds.sugarHigh) {
      // High sugar food (> 22.5g/100g)
      finalScore = min(finalScore, 39);
      cappedBy = cappedBy != null ? min(cappedBy, 39) : 39;
    }

    // Seed oils cap: products made with industrial inflammatory seed oils are capped to Poor/Bad
    final hasSeedOils = _detectSeedOils(facts.ingredientsText, facts.name);
    if (hasSeedOils) {
      finalScore = min(finalScore, 44);
      cappedBy = cappedBy != null ? min(cappedBy, 44) : 44;
    }

    // Incomplete data cap: unverified items with sparse/missing facts cannot pass as healthy
    if (facts.isDataIncomplete) {
      finalScore = min(finalScore, 45);
      cappedBy = cappedBy != null ? min(cappedBy, 45) : 45;
    }

    // NOVA 4 ultra-processed food cannot receive an Excellent passing rating
    if (facts.novaGroup == 4) {
      finalScore = min(finalScore, 54);
      cappedBy = cappedBy != null ? min(cappedBy, 54) : 54;
    }

    final verdict = _verdictForScore(finalScore);

    String? capReasonKey;
    if (cappedBy == 49) {
      capReasonKey = 'cap_high_risk_additive';
    } else if (cappedBy == 74) {
      capReasonKey = 'cap_mod_risk_additive';
    } else if (cappedBy == 14 || cappedBy == 24) {
      capReasonKey = 'cap_sugary_drink';
    } else if (cappedBy == 39) {
      capReasonKey = 'cap_sugary_food';
    } else if (cappedBy == 44) {
      capReasonKey = 'cap_seed_oils';
    } else if (cappedBy == 45) {
      capReasonKey = 'cap_incomplete_data';
    } else if (cappedBy == 54) {
      capReasonKey = 'cap_ultra_processed';
    }

    final breakdown = ScoreBreakdown(
      nutrition: nutritionScore,
      additives: additiveScore,
      processing: processingScore,
      cappedAt: cappedBy,
      capReasonKey: capReasonKey,
      nutritionBadPoints: {
        'energy': badEnergy,
        'sugar': badSugar,
        'sat_fat': badSatFat,
        'salt': badSalt,
      },
      nutritionGoodPoints: {
        'fiber': goodFiber,
        'protein': goodProtein,
      },
    );

    // ── Build Fact Rows (Traffic-Light) ──
    final negatives = <FactRowData>[];
    final positives = <FactRowData>[];

    // Sugar
    if (nut?.sugarG != null) {
      final s = nut!.sugarG!;
      final text = '${_fmt(s)} g';
      final pos = scalePosition(
        s,
        ScoringThresholds.sugarLow,
        ScoringThresholds.sugarHigh,
        45.0,
      );
      if (s > ScoringThresholds.sugarHigh) {
        negatives.add(FactRowData(
          id: 'sugar',
          labelKey: 'row_sugar',
          descKey: 'desc_sugar_high',
          valueText: text,
          level: Level.bad,
          scalePosition: pos,
          value: s,
          unit: 'g',
        ));
      } else if (s > ScoringThresholds.sugarLow) {
        negatives.add(FactRowData(
          id: 'sugar',
          labelKey: 'row_sugar',
          descKey: 'desc_sugar_mod',
          valueText: text,
          level: Level.moderate,
          scalePosition: pos,
          value: s,
          unit: 'g',
        ));
      } else {
        positives.add(FactRowData(
          id: 'sugar',
          labelKey: 'row_sugar',
          descKey: 'desc_sugar_low',
          valueText: text,
          level: Level.good,
          scalePosition: pos,
          value: s,
          unit: 'g',
        ));
      }
    }

    // Saturated Fat
    if (nut?.satFatG != null) {
      final sf = nut!.satFatG!;
      final text = '${_fmt(sf)} g';
      final pos = scalePosition(
        sf,
        ScoringThresholds.satFatLow,
        ScoringThresholds.satFatHigh,
        12.0,
      );
      if (sf > ScoringThresholds.satFatHigh) {
        negatives.add(FactRowData(
          id: 'sat_fat',
          labelKey: 'row_sat_fat',
          descKey: 'desc_sat_fat_high',
          valueText: text,
          level: Level.bad,
          scalePosition: pos,
          value: sf,
          unit: 'g',
        ));
      } else if (sf > ScoringThresholds.satFatLow) {
        negatives.add(FactRowData(
          id: 'sat_fat',
          labelKey: 'row_sat_fat',
          descKey: 'desc_sat_fat_mod',
          valueText: text,
          level: Level.moderate,
          scalePosition: pos,
          value: sf,
          unit: 'g',
        ));
      } else {
        positives.add(FactRowData(
          id: 'sat_fat',
          labelKey: 'row_sat_fat',
          descKey: 'desc_sat_fat_low',
          valueText: text,
          level: Level.good,
          scalePosition: pos,
          value: sf,
          unit: 'g',
        ));
      }
    }

    // Salt
    if (nut?.saltG != null) {
      final salt = nut!.saltG!;
      final text = '${_fmt(salt)} g';
      final pos = scalePosition(
        salt,
        ScoringThresholds.saltLow,
        ScoringThresholds.saltHigh,
        3.0,
      );
      if (salt > ScoringThresholds.saltHigh) {
        negatives.add(FactRowData(
          id: 'salt',
          labelKey: 'row_salt',
          descKey: 'desc_salt_high',
          valueText: text,
          level: Level.bad,
          scalePosition: pos,
          value: salt,
          unit: 'g',
        ));
      } else if (salt > ScoringThresholds.saltLow) {
        negatives.add(FactRowData(
          id: 'salt',
          labelKey: 'row_salt',
          descKey: 'desc_salt_mod',
          valueText: text,
          level: Level.moderate,
          scalePosition: pos,
          value: salt,
          unit: 'g',
        ));
      } else {
        positives.add(FactRowData(
          id: 'salt',
          labelKey: 'row_salt',
          descKey: 'desc_salt_low',
          valueText: text,
          level: Level.good,
          scalePosition: pos,
          value: salt,
          unit: 'g',
        ));
      }
    }

    // Calories
    if (nut?.kcal != null) {
      final cal = nut!.kcal!;
      final text = '${cal.round()} kcal';
      final pos = scalePosition(
        cal,
        ScoringThresholds.calLow,
        ScoringThresholds.calHigh,
        650.0,
      );
      if (cal > ScoringThresholds.calHigh) {
        negatives.add(FactRowData(
          id: 'calories',
          labelKey: 'row_calories',
          descKey: 'desc_calories_high',
          valueText: text,
          level: Level.bad,
          scalePosition: pos,
          value: cal,
          unit: 'kcal',
        ));
      } else if (cal > ScoringThresholds.calLow) {
        negatives.add(FactRowData(
          id: 'calories',
          labelKey: 'row_calories',
          descKey: 'desc_calories_mod',
          valueText: text,
          level: Level.moderate,
          scalePosition: pos,
          value: cal,
          unit: 'kcal',
        ));
      } else {
        positives.add(FactRowData(
          id: 'calories',
          labelKey: 'row_calories',
          descKey: 'desc_calories_low',
          valueText: text,
          level: Level.good,
          scalePosition: pos,
          value: cal,
          unit: 'kcal',
        ));
      }
    }

    // Fibre (only positive if >= 3g)
    if (nut?.fiberG != null && nut!.fiberG! >= ScoringThresholds.fiberHigh) {
      positives.add(FactRowData(
        id: 'fiber',
        labelKey: 'row_fiber',
        descKey: 'desc_fiber_high',
        valueText: '${_fmt(nut.fiberG!)} g',
        level: Level.good,
        scalePosition: (nut.fiberG! / 10.0).clamp(0.0, 1.0),
        value: nut.fiberG!,
        unit: 'g',
      ));
    }

    // Protein (only positive if >= 8g)
    if (nut?.proteinG != null && nut!.proteinG! >= ScoringThresholds.proteinHigh) {
      positives.add(FactRowData(
        id: 'protein',
        labelKey: 'row_protein',
        descKey: 'desc_protein_high',
        valueText: '${_fmt(nut.proteinG!)} g',
        level: Level.good,
        scalePosition: (nut.proteinG! / 25.0).clamp(0.0, 1.0),
        value: nut.proteinG!,
        unit: 'g',
      ));
    }

    // Additives
    if (facts.additives.isEmpty) {
      positives.add(const FactRowData(
        id: 'additives',
        labelKey: 'row_additives',
        descKey: 'desc_no_additives',
        valueText: '0',
        level: Level.good,
      ));
    } else {
      final details = facts.additives.map((a) => '${a.code} ${a.name}'.trim()).toList();
      if (hasHighAdditive) {
        negatives.add(FactRowData(
          id: 'additives',
          labelKey: 'row_additives',
          descKey: 'desc_additives_high',
          valueText: '${facts.additives.length}',
          level: Level.bad,
          detailItems: details,
        ));
      } else if (hasModAdditive) {
        negatives.add(FactRowData(
          id: 'additives',
          labelKey: 'row_additives',
          descKey: 'desc_additives_mod',
          valueText: '${facts.additives.length}',
          level: Level.moderate,
          detailItems: details,
        ));
      } else {
        negatives.add(FactRowData(
          id: 'additives',
          labelKey: 'row_additives_limited',
          descKey: 'desc_additives_limited',
          valueText: '${facts.additives.length}',
          level: Level.limited,
          detailItems: details,
        ));
      }
    }

    // Processing (NOVA)
    if (facts.novaGroup != null) {
      if (facts.novaGroup == 4) {
        negatives.add(const FactRowData(
          id: 'processing',
          labelKey: 'row_processing',
          descKey: 'desc_ultra_processed',
          valueText: 'NOVA 4',
          level: Level.bad,
        ));
      } else if (facts.novaGroup == 3) {
        negatives.add(const FactRowData(
          id: 'processing',
          labelKey: 'row_processing',
          descKey: 'desc_processed',
          valueText: 'NOVA 3',
          level: Level.moderate,
        ));
      } else if (facts.novaGroup == 1 || facts.novaGroup == 2) {
        positives.add(FactRowData(
          id: 'processing',
          labelKey: 'row_processing',
          descKey: 'desc_unprocessed',
          valueText: 'NOVA ${facts.novaGroup}',
          level: Level.good,
        ));
      }
    }

    // Organic
    if (facts.isOrganic) {
      positives.add(const FactRowData(
        id: 'organic',
        labelKey: 'row_organic',
        descKey: 'desc_organic',
        valueText: '✓',
        level: Level.good,
      ));
    }

    // Seed Oils
    if (hasSeedOils) {
      negatives.add(const FactRowData(
        id: 'seed_oils',
        labelKey: 'row_seed_oils',
        descKey: 'desc_seed_oils_flagged',
        valueText: 'Refined Seed Oils',
        level: Level.bad,
        scalePosition: 1.0,
      ));
    }

    // Incomplete Data Warning
    if (facts.isDataIncomplete) {
      negatives.add(const FactRowData(
        id: 'incomplete_data',
        labelKey: 'row_incomplete_data',
        descKey: 'desc_incomplete_data',
        valueText: 'Unverified',
        level: Level.moderate,
        scalePosition: 0.8,
      ));
    }

    // Sort Negatives: worst first (bad -> moderate -> limited)
    negatives.sort((a, b) => b.level.index.compareTo(a.level.index));

    // Reorder based on health goal (Section 9.8)
    if (goal != null && goal.isNotEmpty) {
      final g = goal.toLowerCase();
      if (g.contains('weight')) {
        _prioritizeRows(negatives, ['calories', 'sugar']);
      } else if (g.contains('toxin')) {
        _prioritizeRows(negatives, ['additives', 'processing']);
      } else if (g.contains('skin')) {
        _prioritizeRows(negatives, ['sugar']);
      }
    }

    // Check Diet Preferences
    if (diet != null && diet.isNotEmpty && diet != 'none') {
      final d = diet.toLowerCase();
      final ingLower = facts.name.toLowerCase();
      bool conflict = false;
      String conflictReason = '';

      if (d.contains('vegan')) {
        if (ingLower.contains('milk') ||
            ingLower.contains('cheese') ||
            ingLower.contains('whey') ||
            ingLower.contains('egg') ||
            ingLower.contains('gelatin') ||
            ingLower.contains('meat') ||
            ingLower.contains('beef') ||
            ingLower.contains('pork')) {
          conflict = true;
          conflictReason = 'Contains animal products';
        }
      } else if (d.contains('gluten')) {
        if (ingLower.contains('wheat') ||
            ingLower.contains('barley') ||
            ingLower.contains('rye') ||
            ingLower.contains('flour')) {
          conflict = true;
          conflictReason = 'Contains gluten';
        }
      }

      if (conflict) {
        negatives.insert(
          0,
          FactRowData(
            id: 'diet_conflict',
            labelKey: 'row_diet_conflict',
            descKey: conflictReason,
            valueText: '!',
            level: Level.bad,
          ),
        );
      }
    }

    final hasEstimates = facts.sources.values.any((s) => s == FactSource.aiEstimate);

    return ProductVerdict(
      score: finalScore,
      verdict: verdict,
      negatives: negatives,
      positives: positives,
      overview: '',
      roast: null,
      hasEstimates: hasEstimates,
      cappedBy: cappedBy,
      servingSizeText: facts.servingSizeG != null ? '${facts.servingSizeG!.round()} g' : null,
      isCosmetic: false,
      breakdown: breakdown,
    );
  }

  // ─────────────────────────────────────────────────────────────
  // 2. Cosmetic Scoring (0..100)
  // ─────────────────────────────────────────────────────────────
  static ProductVerdict scoreCosmetic(
    ProductFacts facts, {
    String? skinType,
  }) {
    final ingredients = facts.cosmeticIngredients;
    final highRisk = ingredients.where((i) => i.risk == RiskLevel.high).toList();
    final modRisk = ingredients.where((i) => i.risk == RiskLevel.moderate).toList();
    final limRisk = ingredients.where((i) => i.risk == RiskLevel.limited).toList();
    final helpers = ingredients.where((i) => i.concerns.contains(SkinConcern.helper)).toList();
    final poreCloggers = ingredients.where((i) => i.concerns.contains(SkinConcern.pores)).toList();
    final fragrances = ingredients.where((i) => i.concerns.contains(SkinConcern.fragrance)).toList();
    final irritants = ingredients.where((i) => i.concerns.contains(SkinConcern.irritant)).toList();
    final hormones = ingredients.where((i) => i.concerns.contains(SkinConcern.hormones)).toList();

    int score = 100;
    if (highRisk.isNotEmpty) {
      score = (24 - (highRisk.length - 1) * 4).clamp(10, 24);
    } else if (modRisk.isNotEmpty) {
      score = (49 - (modRisk.length - 1) * 6).clamp(25, 49);
    } else if (limRisk.isNotEmpty) {
      score = (74 - (limRisk.length - 1) * 6).clamp(50, 74);
    } else {
      score = 85 + (helpers.isNotEmpty ? 8 : 0) + (fragrances.isEmpty ? 7 : 0);
      score = score.clamp(75, 100);
    }

    final verdict = _verdictForScore(score);

    final negatives = <FactRowData>[];
    final positives = <FactRowData>[];

    // Hormone concerns
    if (hormones.isNotEmpty) {
      negatives.add(FactRowData(
        id: 'hormones',
        labelKey: 'row_hormones',
        descKey: 'desc_hormones',
        valueText: '${hormones.length}',
        level: Level.bad,
        detailItems: hormones.map((h) => h.name).toList(),
      ));
    }

    // Irritants
    if (irritants.isNotEmpty) {
      final isHigh = irritants.any((i) => i.risk == RiskLevel.high);
      negatives.add(FactRowData(
        id: 'irritants',
        labelKey: 'row_irritants',
        descKey: 'desc_irritants',
        valueText: '${irritants.length}',
        level: isHigh ? Level.bad : Level.moderate,
        detailItems: irritants.map((i) => i.name).toList(),
      ));
    }

    // Pores
    if (poreCloggers.isNotEmpty) {
      negatives.add(FactRowData(
        id: 'pores',
        labelKey: 'row_pores',
        descKey: 'desc_pores_high',
        valueText: '${poreCloggers.length}',
        level: Level.moderate,
        detailItems: poreCloggers.map((p) => p.name).toList(),
      ));
    } else {
      positives.add(const FactRowData(
        id: 'pores',
        labelKey: 'row_pores',
        descKey: 'desc_pores_low',
        valueText: '✓',
        level: Level.good,
      ));
    }

    // Fragrance
    if (fragrances.isNotEmpty) {
      negatives.add(const FactRowData(
        id: 'fragrance',
        labelKey: 'row_fragrance',
        descKey: 'desc_fragrance_yes',
        valueText: 'Parfum',
        level: Level.moderate,
      ));
    } else {
      positives.add(const FactRowData(
        id: 'fragrance',
        labelKey: 'row_fragrance',
        descKey: 'desc_fragrance_no',
        valueText: '✓',
        level: Level.good,
      ));
    }

    // Skin Helpers
    if (helpers.isNotEmpty) {
      positives.add(FactRowData(
        id: 'skin_helpers',
        labelKey: 'row_skin_helpers',
        descKey: 'desc_skin_helpers',
        valueText: '${helpers.length}',
        level: Level.good,
        detailItems: helpers.map((h) => h.name).toList(),
      ));
    }

    // Skin type adaptation (Section 9.7)
    if (skinType != null && skinType.isNotEmpty) {
      final st = skinType.toLowerCase();
      if (st.contains('oily') && poreCloggers.isNotEmpty) {
        negatives.insert(
          0,
          const FactRowData(
            id: 'skin_type',
            labelKey: 'row_skin_type',
            descKey: 'desc_skin_oily_clog',
            valueText: '!',
            level: Level.moderate,
          ),
        );
      } else if (st.contains('dry') && helpers.isNotEmpty) {
        positives.insert(
          0,
          const FactRowData(
            id: 'skin_type',
            labelKey: 'row_skin_type',
            descKey: 'desc_skin_dry_helper',
            valueText: '✓',
            level: Level.good,
          ),
        );
      } else if (st.contains('sensitive') && (irritants.isNotEmpty || fragrances.isNotEmpty)) {
        negatives.insert(
          0,
          const FactRowData(
            id: 'skin_type',
            labelKey: 'row_skin_type',
            descKey: 'desc_skin_sensitive_irritate',
            valueText: '!',
            level: Level.moderate,
          ),
        );
      }
    }

    negatives.sort((a, b) => b.level.index.compareTo(a.level.index));

    final hasEstimates = facts.sources.values.any((s) => s == FactSource.aiEstimate);

    return ProductVerdict(
      score: score,
      verdict: verdict,
      negatives: negatives,
      positives: positives,
      overview: '',
      roast: null,
      hasEstimates: hasEstimates,
      isCosmetic: true,
    );
  }

  // ─────────────────────────────────────────────────────────────
  // 3. Legacy Adapter for OfflineDB & OCR (`computeScore`)
  // ─────────────────────────────────────────────────────────────
  static Map<String, dynamic> computeScore({
    required String productName,
    String? brand,
    String? ingredients,
    double? sugarG,
    double? satFatG,
    double? sodiumMg,
    int? calories,
    bool isCosmetic = false,
  }) {
    final ingList = (ingredients ?? '')
        .split(RegExp(r'[,;]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    if (isCosmetic) {
      final facts = ProductFacts(
        name: productName,
        brand: brand ?? '',
        category: ProductCategory.cosmetic,
        cosmeticIngredients: ingList.map(CosmeticDatabase.evaluateIngredient).toList(),
      );
      final verdict = scoreCosmetic(facts);
      final score10 = (verdict.score / 10.0).clamp(0.0, 10.0);

      return {
        'health_rating': score10,
        'score100': verdict.score,
        'verdict': verdict.verdict.name,
        'nova_score': 0,
        'ancestral_score': score10,
        'toxicity_score': (10.0 - score10).clamp(0.0, 10.0),
        'brutal_roast': verdict.score >= 50 ? 'Clean formula.' : 'Contains harsh ingredients.',
        'smart_swap': '',
        'calories_per_serving': 0,
        'manufacturing_process': '',
        'image_search_query': productName,
        'health_summary': verdict.score >= 50 ? 'Good cosmetic rating' : 'Use with caution',
        'red_flags': verdict.negatives.map((n) => n.id).toList(),
        'better_alternatives': <String>[],
        'radar_metrics': {
          'macros': 5.0,
          'sugars': 5.0,
          'processing': 5.0,
          'longevity': 5.0,
          'additives': 5.0,
        },
        'analysis_mode': 'cosmetic',
        'product_facts': facts,
        'product_verdict': verdict,
      };
    }

    // Food evaluation
    final saltG = sodiumMg != null ? (sodiumMg / 1000.0) * 2.5 : null;
    final additives = AdditiveDatabase.extractAdditives(ingredients);

    final nameLower = productName.toLowerCase();
    final isBeverage = nameLower.contains('coca') ||
        nameLower.contains('cola') ||
        nameLower.contains('coke') ||
        nameLower.contains('pepsi') ||
        nameLower.contains('soda') ||
        nameLower.contains('drink') ||
        nameLower.contains('juice') ||
        nameLower.contains('water') ||
        nameLower.contains('tea') ||
        nameLower.contains('sprite') ||
        nameLower.contains('fanta') ||
        nameLower.contains('beverage');

    final nova = additives.isNotEmpty
        ? 4
        : ((sugarG != null && sugarG > 22.5)
            ? 4
            : ((isBeverage && sugarG != null && sugarG > 5.0) ? 4 : 1));

    final facts = ProductFacts(
      name: productName,
      brand: brand ?? '',
      category: isBeverage ? ProductCategory.beverage : ProductCategory.food,
      nutrition: NutritionPer100(
        kcal: calories?.toDouble(),
        sugarG: sugarG,
        satFatG: satFatG,
        saltG: saltG,
      ),
      additives: additives,
      novaGroup: nova,
      ingredientsText: ingredients ?? '',
    );

    final verdict = scoreFood(facts);
    final score10 = (verdict.score / 10.0).clamp(0.0, 10.0);

    return {
      'health_rating': score10,
      'score100': verdict.score,
      'verdict': verdict.verdict.name,
      'nova_score': facts.novaGroup ?? 3,
      'ancestral_score': score10,
      'toxicity_score': (10.0 - score10).clamp(0.0, 10.0),
      'brutal_roast': verdict.score >= 50 ? 'Looking good!' : 'Not the healthiest choice.',
      'smart_swap': '',
      'calories_per_serving': calories ?? 0,
      'manufacturing_process': '',
      'image_search_query': productName,
      'health_summary': verdict.score >= 50 ? 'Nutritionally balanced' : 'High in concerns',
      'red_flags': verdict.negatives.map((n) => n.id).toList(),
      'better_alternatives': <String>[],
      'radar_metrics': {
        'macros': (score10 + 0.5).clamp(1.0, 10.0),
        'sugars': (10.0 - ((sugarG ?? 5.0) / 3.0)).clamp(1.0, 10.0),
        'processing': facts.novaGroup == 4 ? 2.0 : 8.0,
        'longevity': score10,
        'additives': additives.isEmpty ? 10.0 : 4.0,
      },
      'product_facts': facts,
      'product_verdict': verdict,
    };
  }

  // ─────────────────────────────────────────────────────────────
  // Helper methods
  // ─────────────────────────────────────────────────────────────
  static Verdict _verdictForScore(int score) {
    if (score >= 75) return Verdict.excellent;
    if (score >= 50) return Verdict.good;
    if (score >= 25) return Verdict.poor;
    return Verdict.bad;
  }

  /// Piecewise 4-zone scale mapper aligned with 25% color segments:
  /// [0.04, 0.50] = green (<= low), (0.50, 0.75] = orange (<= high), (0.75, 0.97] = red (> high).
  static double scalePosition(
    double value,
    double low,
    double high,
    double maxVal,
  ) {
    if (value <= low) {
      final ratio = max(0.0, value) / max(low, 0.0001);
      return (0.04 + ratio * 0.46).clamp(0.04, 0.50);
    }
    if (value <= high) {
      final ratio = (value - low) / max(high - low, 0.0001);
      return (0.50 + ratio * 0.25).clamp(0.501, 0.75);
    }
    final ratio = (value - high) / max(maxVal - high, 0.0001);
    return (0.75 + min(1.0, ratio) * 0.22).clamp(0.751, 0.97);
  }

  static String _fmt(double val) {
    if (val == val.roundToDouble()) return val.toInt().toString();
    return val.toStringAsFixed(1);
  }

  static void _prioritizeRows(List<FactRowData> list, List<String> priorityIds) {
    final highPriority = <FactRowData>[];
    final remaining = <FactRowData>[];

    for (final item in list) {
      if (priorityIds.contains(item.id)) {
        highPriority.add(item);
      } else {
        remaining.add(item);
      }
    }

    list
      ..clear()
      ..addAll(highPriority)
      ..addAll(remaining);
  }
}
