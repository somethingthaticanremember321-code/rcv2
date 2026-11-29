import 'package:flutter_test/flutter_test.dart';
import 'package:yuck/models/macro_split.dart';
import 'package:yuck/models/product_facts.dart';
import 'package:yuck/models/product_verdict.dart';
import 'package:yuck/data/effect_rules.dart';
import 'package:yuck/data/additive_risk.dart';
import 'package:yuck/data/demo_products.dart';

void main() {
  group('MacroSplit Calculation Tests', () {
    test('Calculates caloric proportions using standard Atwater factors (4/9/4 kcal)', () {
      // 50g carbs (200 kcal), 20g fat (180 kcal), 10g protein (40 kcal) => 420 kcal total
      const nutrition = NutritionPer100(
        kcal: 420,
        carbsG: 50.0,
        sugarG: 25.0,
        fatG: 20.0,
        satFatG: 10.0,
        proteinG: 10.0,
        saltG: 0.5,
      );

      final split = MacroSplit.from(nutrition);
      expect(split, isNotNull);

      // Total kcal: 50*4 + 20*9 + 10*4 = 200 + 180 + 40 = 420
      // carbs: 200/420 ~ 0.476
      // fat: 180/420 ~ 0.428
      // protein: 40/420 ~ 0.095
      expect(split!.carbPct + split.fatPct + split.proteinPct, closeTo(1.0, 0.01));
      expect(split.carbPct, closeTo(0.476, 0.01));
      expect(split.fatPct, closeTo(0.428, 0.01));
      expect(split.proteinPct, closeTo(0.095, 0.01));

      // Sub-shares: sugar is 25/50 = 50% of carbs
      expect(split.sugarShareOfCarbs, closeTo(0.5, 0.01));
      // Sat-fat is 10/20 = 50% of fat
      expect(split.satShareOfFat, closeTo(0.5, 0.01));
    });

    test('Handles zero calorie / diet items safely without division by zero', () {
      const dietNutrition = NutritionPer100(
        kcal: 0,
        carbsG: 0,
        sugarG: 0,
        fatG: 0,
        proteinG: 0,
        saltG: 0,
      );

      final split = MacroSplit.from(dietNutrition);
      expect(split, isNull);
    });

    test('Calculates KitKat macros accurately', () {
      final kitKatNutrition = DemoProductsData.kitKat.facts.nutrition;
      expect(kitKatNutrition, isNotNull);

      final split = MacroSplit.from(kitKatNutrition!);
      expect(split, isNotNull);
      // KitKat is dominant in sugar/carbs and saturated fat
      expect(split!.carbPct, greaterThan(0.40));
      expect(split.fatPct, greaterThan(0.35));
      expect(split.sugarShareOfCarbs, greaterThan(0.50));
    });
  });

  group('EffectRules Body Impact Tests', () {
    test('Flags sugar spike and sat-fat for high-sugar confectionery (KitKat)', () {
      final effects = EffectRules.evaluate(DemoProductsData.kitKat.facts);

      expect(effects, isNotEmpty);
      final keys = effects.map((e) => e.key).toList();

      expect(keys, contains('effect_sugar_spike'));
      expect(keys, contains('effect_sat_fat'));

      final sugarEffect = effects.firstWhere((e) => e.key == 'effect_sugar_spike');
      expect(sugarEffect.level, Level.bad);
      expect(sugarEffect.icon, 'lightning');
    });

    test('Generates positive steady energy for avocado', () {
      final effects = EffectRules.evaluate(DemoProductsData.avocado.facts);

      expect(effects, isNotEmpty);
      final keys = effects.map((e) => e.key).toList();

      expect(keys, contains('effect_steady_energy'));

      final steadyEffect = effects.firstWhere((e) => e.key == 'effect_steady_energy');
      expect(steadyEffect.level, Level.good);
    });
  });

  group('AdditiveDatabase & Metadata Tests', () {
    test('Contains rich curated clinical context for key additives', () {
      // E476 (Polyglycerol polyricinoleate)
      final e476 = AdditiveDatabase.getMetadata('E476');
      expect(e476, isNotNull);
      expect(e476!.euStatusKey, 'additive_eu_permitted');
      expect(e476.purposeKey, 'additive_e476_purpose');
      expect(e476.concernKey, 'additive_e476_concern');

      // E171 (Titanium Dioxide - Banned in EU)
      final e171 = AdditiveDatabase.getMetadata('E171');
      expect(e171, isNotNull);
      expect(e171!.euStatusKey, 'additive_eu_banned');

      // E951 (Aspartame)
      final e951 = AdditiveDatabase.getMetadata('E951');
      expect(e951, isNotNull);
      expect(e951!.euStatusKey, isNotEmpty);
    });

    test('Handles case-insensitivity and whitespace in additive code queries', () {
      final metaLower = AdditiveDatabase.getMetadata('e476');
      expect(metaLower, isNotNull);

      final metaSpaced = AdditiveDatabase.getMetadata(' E476 ');
      expect(metaSpaced, isNotNull);
    });
  });

  group('DemoProducts Bundle Tests', () {
    test('All demo products are non-null and have complete facts and verdicts', () {
      expect(DemoProductsData.all.length, 3);

      for (final demo in DemoProductsData.all) {
        expect(demo.facts.barcode, isNotNull);
        expect(demo.facts.barcode, isNotEmpty);
        expect(demo.facts.name, isNotEmpty);
        expect(demo.verdict.score, inInclusiveRange(0, 100));
        expect(demo.verdict.keyTakeaways, isNotEmpty);
        expect(demo.verdict.breakdown, isNotNull);
        expect(demo.verdict.breakdown!.nutrition, inInclusiveRange(0.0, 60.0));
        expect(demo.verdict.breakdown!.additives, inInclusiveRange(0.0, 30.0));
        expect(demo.verdict.breakdown!.processing, inInclusiveRange(0.0, 10.0));
      }
    });

    test('Alternative swap items exist and do not carry artificial +15 fake scores', () {
      final kitKat = DemoProductsData.kitKat;
      expect(kitKat.verdict.alternatives, isNotEmpty);

      final alt = kitKat.verdict.alternatives.first;
      expect(alt.name, isNotEmpty);
      expect(alt.reason, isNotNull);
      expect(alt.reason, isNotEmpty);
      // Alternative score should be genuine (e.g. 82) rather than kitKat.score + 15
      expect(alt.score, isNot(kitKat.verdict.score + 15));
    });
  });
}
