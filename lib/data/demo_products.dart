import '../models/product_facts.dart';
import '../models/product_verdict.dart';

class DemoProduct {
  final ProductFacts facts;
  final ProductVerdict verdict;

  const DemoProduct({required this.facts, required this.verdict});
}

class DemoProductsData {
  static final DemoProduct kitKat = DemoProduct(
    facts: const ProductFacts(
      name: 'KitKat 4-Finger Milk Chocolate',
      brand: 'Nestlé',
      barcode: '5000159461122',
      category: ProductCategory.food,
      nutrition: NutritionPer100(
        kcal: 518,
        carbsG: 64.5,
        sugarG: 47.6,
        fatG: 26.0,
        satFatG: 14.8,
        saltG: 0.22,
        fiberG: 1.8,
        proteinG: 6.8,
      ),
      servingSizeG: 41.5,
      additives: [
        AdditiveFact(code: 'E476', name: 'Polyglycerol polyricinoleate', risk: RiskLevel.limited),
        AdditiveFact(code: 'E322', name: 'Lecithins', risk: RiskLevel.limited),
        AdditiveFact(code: 'E500', name: 'Sodium bicarbonate', risk: RiskLevel.limited),
      ],
      novaGroup: 4,
    ),
    verdict: const ProductVerdict(
      score: 18,
      verdict: Verdict.bad,
      isCosmetic: false,
      breakdown: ScoreBreakdown(
        nutrition: 8.0,
        additives: 24.0,
        processing: 2.0,
      ),
      keyTakeaways: [
        'Excessive sugar (47.6g/100g)',
        'High saturated fats',
        'Ultra-processed snack (NOVA 4)',
      ],
      negatives: [
        FactRowData(
          id: 'sugar',
          labelKey: 'row_sugar',
          descKey: 'desc_sugar_high',
          valueText: '47.6 g',
          value: 47.6,
          unit: 'g',
          level: Level.bad,
        ),
        FactRowData(
          id: 'sat_fat',
          labelKey: 'row_sat_fat',
          descKey: 'desc_sat_fat_high',
          valueText: '14.8 g',
          value: 14.8,
          unit: 'g',
          level: Level.bad,
        ),
        FactRowData(
          id: 'calories',
          labelKey: 'row_calories',
          descKey: 'desc_calories_high',
          valueText: '518 kcal',
          value: 518,
          unit: 'kcal',
          level: Level.bad,
        ),
        FactRowData(
          id: 'processing',
          labelKey: 'row_processing',
          descKey: 'desc_ultra_processed',
          valueText: 'NOVA 4',
          level: Level.bad,
        ),
      ],
      positives: [
        FactRowData(
          id: 'salt',
          labelKey: 'row_salt',
          descKey: 'desc_salt_low',
          valueText: '0.22 g',
          value: 0.22,
          unit: 'g',
          level: Level.good,
        ),
      ],
      overview: 'High in simple sugars and saturated fat. Contains E476 emulsifier and is classified as ultra-processed.',
      roast: 'More sugar than chocolate! Your insulin is doing gymnastics.',
      alternatives: [
        Alternative(
          name: 'Dark Chocolate 85% Cocoa',
          brand: 'Lindt Excellence',
          score: 78,
          verdict: Verdict.good,
          reason: '3x less sugar and rich in cacao antioxidants',
        ),
        Alternative(
          name: 'Raw Cacao & Almond Bar',
          brand: 'Nākd',
          score: 88,
          verdict: Verdict.excellent,
          reason: '100% natural cold-pressed fruit & nuts with no added sugar',
        ),
      ],
    ),
  );

  static final DemoProduct avocado = DemoProduct(
    facts: const ProductFacts(
      name: 'Fresh Hass Avocado',
      brand: 'Whole Food',
      barcode: '0000000000001',
      category: ProductCategory.food,
      nutrition: NutritionPer100(
        kcal: 160,
        carbsG: 8.5,
        sugarG: 0.7,
        fatG: 14.7,
        satFatG: 2.1,
        saltG: 0.01,
        fiberG: 6.7,
        proteinG: 2.0,
      ),
      servingSizeG: 150,
      additives: [],
      novaGroup: 1,
    ),
    verdict: const ProductVerdict(
      score: 92,
      verdict: Verdict.excellent,
      isCosmetic: false,
      breakdown: ScoreBreakdown(
        nutrition: 52.0,
        additives: 30.0,
        processing: 10.0,
      ),
      keyTakeaways: [
        'Rich in monounsaturated fats',
        'Excellent dietary fiber (6.7g)',
        'Unprocessed whole food (NOVA 1)',
      ],
      negatives: [],
      positives: [
        FactRowData(
          id: 'fiber',
          labelKey: 'row_fiber',
          descKey: 'desc_fiber_high',
          valueText: '6.7 g',
          value: 6.7,
          unit: 'g',
          level: Level.good,
        ),
        FactRowData(
          id: 'sugar',
          labelKey: 'row_sugar',
          descKey: 'desc_sugar_low',
          valueText: '0.7 g',
          value: 0.7,
          unit: 'g',
          level: Level.good,
        ),
        FactRowData(
          id: 'salt',
          labelKey: 'row_salt',
          descKey: 'desc_salt_low',
          valueText: '0.01 g',
          value: 0.01,
          unit: 'g',
          level: Level.good,
        ),
        FactRowData(
          id: 'processing',
          labelKey: 'row_processing',
          descKey: 'desc_unprocessed',
          valueText: 'NOVA 1',
          level: Level.good,
        ),
      ],
      overview: 'Superb whole food with healthy omega fats, zero added sugars, and optimal fiber content.',
      alternatives: [],
    ),
  );

  static final DemoProduct dietCoke = DemoProduct(
    facts: const ProductFacts(
      name: 'Diet Cola / Zero Sugar',
      brand: 'The Coca-Cola Company',
      barcode: '5449000000996',
      category: ProductCategory.beverage,
      nutrition: NutritionPer100(
        kcal: 1,
        carbsG: 0.0,
        sugarG: 0.0,
        fatG: 0.0,
        satFatG: 0.0,
        saltG: 0.02,
        fiberG: 0.0,
        proteinG: 0.0,
      ),
      servingSizeG: 330,
      additives: [
        AdditiveFact(code: 'E951', name: 'Aspartame', risk: RiskLevel.moderate),
        AdditiveFact(code: 'E950', name: 'Acesulfame K', risk: RiskLevel.moderate),
        AdditiveFact(code: 'E150d', name: 'Sulphite ammonia caramel', risk: RiskLevel.moderate),
        AdditiveFact(code: 'E338', name: 'Phosphoric acid', risk: RiskLevel.limited),
      ],
      novaGroup: 4,
    ),
    verdict: const ProductVerdict(
      score: 36,
      verdict: Verdict.poor,
      isCosmetic: false,
      breakdown: ScoreBreakdown(
        nutrition: 45.0,
        additives: 12.0,
        processing: 2.0,
        cappedAt: 74,
        capReasonKey: 'cap_mod_risk_additive',
      ),
      keyTakeaways: [
        'Zero calories and zero sugar',
        'Multiple artificial sweeteners (Aspartame)',
        'Ultra-processed soda formulation',
      ],
      negatives: [
        FactRowData(
          id: 'additives',
          labelKey: 'row_additives',
          descKey: 'desc_additives_mod',
          valueText: '4 additives',
          level: Level.moderate,
        ),
        FactRowData(
          id: 'processing',
          labelKey: 'row_processing',
          descKey: 'desc_ultra_processed',
          valueText: 'NOVA 4',
          level: Level.bad,
        ),
      ],
      positives: [
        FactRowData(
          id: 'sugar',
          labelKey: 'row_sugar',
          descKey: 'desc_sugar_low',
          valueText: '0.0 g',
          value: 0.0,
          unit: 'g',
          level: Level.good,
        ),
        FactRowData(
          id: 'calories',
          labelKey: 'row_calories',
          descKey: 'desc_calories_low',
          valueText: '1 kcal',
          value: 1,
          unit: 'kcal',
          level: Level.good,
        ),
      ],
      overview: 'Zero sugar and zero calories, but relies on synthetic sweeteners (Aspartame & Ace-K) and caramel coloring.',
      roast: 'No calories, but chemistry lab in a can.',
      alternatives: [
        Alternative(
          name: 'Sparkling Mineral Water with Lemon',
          brand: 'San Pellegrino Essenza',
          score: 95,
          verdict: Verdict.excellent,
          reason: '100% natural bubbles with fruit essence and no artificial sweeteners',
        ),
        Alternative(
          name: 'Cold Brew Hibiscus Iced Tea',
          brand: 'Teapigs',
          score: 90,
          verdict: Verdict.excellent,
          reason: 'Naturally sweet herbal infusion packed with vitamin C',
        ),
      ],
    ),
  );

  static final List<DemoProduct> all = [kitKat, avocado, dietCoke];
}
