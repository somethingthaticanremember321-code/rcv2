import 'package:flutter_test/flutter_test.dart';
import 'package:yuck/models/product_facts.dart';
import 'package:yuck/models/product_verdict.dart';
import 'package:yuck/services/scoring_service.dart';

void main() {
  group('ScoringService nutrient scalePosition', () {
    test('FSA/EFSA salt > 1.5g/100g maps to Level.bad and red quartile (> 0.75)', () {
      const highSalt = ProductFacts(
        barcode: '0001',
        name: 'High Salt Chips',
        brand: 'Snack',
        category: ProductCategory.food,
        nutrition: NutritionPer100(kcal: 220, saltG: 1.8),
      );
      final badVerdict = ScoringService.scoreFood(highSalt);
      final badSalt = badVerdict.negatives.firstWhere((r) => r.id == 'salt');
      expect(badSalt.level, Level.bad);
      expect(badSalt.scalePosition, isNotNull);
      expect(badSalt.scalePosition!, greaterThan(0.75));
      expect(badSalt.scalePosition!, lessThanOrEqualTo(0.97));

      const modSalt = ProductFacts(
        barcode: '0002',
        name: 'Moderate Salt Crackers',
        brand: 'Bakery',
        category: ProductCategory.food,
        nutrition: NutritionPer100(kcal: 200, saltG: 0.8),
      );
      final modVerdict = ScoringService.scoreFood(modSalt);
      final modRow = modVerdict.negatives.firstWhere((r) => r.id == 'salt');
      expect(modRow.level, Level.moderate);
      expect(modRow.scalePosition!, greaterThan(0.50));
      expect(modRow.scalePosition!, lessThanOrEqualTo(0.75));

      const lowSalt = ProductFacts(
        barcode: '0003',
        name: 'Low Salt Soup',
        brand: 'Clean',
        category: ProductCategory.food,
        nutrition: NutritionPer100(kcal: 120, saltG: 0.2),
      );
      final lowVerdict = ScoringService.scoreFood(lowSalt);
      final lowRow = lowVerdict.positives.firstWhere((r) => r.id == 'salt');
      expect(lowRow.level, Level.good);
      expect(lowRow.scalePosition!, lessThanOrEqualTo(0.50));
    });
  });
}
