import 'package:flutter_test/flutter_test.dart';
import 'package:yuck/models/product_facts.dart';
import 'package:yuck/models/product_verdict.dart';
import 'package:yuck/services/scoring_service.dart';

void main() {
  group('ScoringService Rule-Based Engine Tests', () {
    test('Pure water scores 100 with excellent verdict', () {
      const facts = ProductFacts(
        name: 'Spring Water',
        category: ProductCategory.beverage,
        nutrition: NutritionPer100(kcal: 0, sugarG: 0, satFatG: 0, saltG: 0),
        additives: [],
      );

      final verdict = ScoringService.scoreFood(facts);
      expect(verdict.score, equals(100));
      expect(verdict.verdict, equals(Verdict.excellent));
      expect(verdict.negatives, isEmpty);
      expect(verdict.positives, isNotEmpty);
    });

    test('Sugary drink scores bad (<= 25)', () {
      const facts = ProductFacts(
        name: 'Super Cola',
        category: ProductCategory.beverage,
        nutrition: NutritionPer100(
          kcal: 180,
          sugarG: 39, // very high sugar for drink
          satFatG: 0,
          saltG: 0.1,
          fiberG: 0,
          proteinG: 0,
        ),
        novaGroup: 4,
      );

      final verdict = ScoringService.scoreFood(facts);
      expect(verdict.score, lessThanOrEqualTo(25));
      expect(verdict.verdict, equals(Verdict.bad));
      expect(verdict.negatives.any((n) => n.id == 'sugar' && n.level == Level.bad), isTrue);
    });

    test('Plain nuts score good/excellent (>= 75)', () {
      const facts = ProductFacts(
        name: 'Raw Almonds',
        category: ProductCategory.food,
        nutrition: NutritionPer100(
          kcal: 579,
          sugarG: 4.4, // low sugar
          satFatG: 3.8,
          saltG: 0.01,
          fiberG: 12.5, // high fiber
          proteinG: 21.2, // high protein
        ),
        novaGroup: 1,
        isOrganic: true,
      );

      final verdict = ScoringService.scoreFood(facts);
      expect(verdict.score, greaterThanOrEqualTo(75));
      expect(verdict.verdict, equals(Verdict.excellent));
      expect(verdict.positives.any((p) => p.id == 'fiber'), isTrue);
      expect(verdict.positives.any((p) => p.id == 'protein'), isTrue);
    });

    test('High-risk additive caps score at 49', () {
      const facts = ProductFacts(
        name: 'Low Fat Ham with Nitrite',
        category: ProductCategory.food,
        nutrition: NutritionPer100(
          kcal: 110,
          sugarG: 0.5,
          satFatG: 1.0,
          saltG: 0.8,
          proteinG: 18.0,
        ),
        additives: [
          AdditiveFact(code: 'E250', name: 'Sodium nitrite', risk: RiskLevel.high),
        ],
        novaGroup: 4,
      );

      final verdict = ScoringService.scoreFood(facts);
      expect(verdict.score, lessThanOrEqualTo(49));
      expect(verdict.cappedBy, equals(49));
      expect(verdict.verdict, isIn([Verdict.poor, Verdict.bad]));
      expect(verdict.negatives.any((n) => n.id == 'additives' && n.level == Level.bad), isTrue);
    });

    test('Cosmetic scoring obeys worst-ingredient rule', () {
      // High-risk cosmetic ingredient
      const badCosmetic = ProductFacts(
        name: 'Anti-Aging Night Cream',
        category: ProductCategory.cosmetic,
        cosmeticIngredients: [
          CosmeticIngredientFact(
            name: 'Isobutylparaben',
            risk: RiskLevel.high,
            concerns: {SkinConcern.hormones},
          ),
          CosmeticIngredientFact(
            name: 'Glycerin',
            risk: RiskLevel.none,
            concerns: {SkinConcern.helper},
          ),
        ],
      );

      final badVerdict = ScoringService.scoreCosmetic(badCosmetic);
      expect(badVerdict.score, inInclusiveRange(10, 24));
      expect(badVerdict.verdict, equals(Verdict.bad));
      expect(badVerdict.negatives.any((n) => n.id == 'hormones'), isTrue);

      // Clean cosmetic with helpers and fragrance-free
      const cleanCosmetic = ProductFacts(
        name: 'Barrier Recovery Cream',
        category: ProductCategory.cosmetic,
        cosmeticIngredients: [
          CosmeticIngredientFact(
            name: 'Ceramides',
            risk: RiskLevel.none,
            concerns: {SkinConcern.helper},
          ),
          CosmeticIngredientFact(
            name: 'Hyaluronic Acid',
            risk: RiskLevel.none,
            concerns: {SkinConcern.helper},
          ),
        ],
      );

      final cleanVerdict = ScoringService.scoreCosmetic(cleanCosmetic);
      expect(cleanVerdict.score, greaterThanOrEqualTo(85));
      expect(cleanVerdict.verdict, equals(Verdict.excellent));
      expect(cleanVerdict.positives.any((p) => p.id == 'skin_helpers'), isTrue);
      expect(cleanVerdict.positives.any((p) => p.id == 'fragrance'), isTrue);
    });

    test('Seed oils trigger hard cap <= 44 and flag negative row', () {
      const seedOilFood = ProductFacts(
        name: 'Potato Chips in Canola Oil',
        category: ProductCategory.food,
        nutrition: NutritionPer100(
          kcal: 500,
          sugarG: 1.0,
          satFatG: 2.0,
          saltG: 0.5,
        ),
        ingredientsText: 'Potatoes, canola oil, salt',
        novaGroup: 3,
      );

      final verdict = ScoringService.scoreFood(seedOilFood);
      expect(verdict.score, lessThanOrEqualTo(44));
      expect(verdict.negatives.any((n) => n.id == 'seed_oils'), isTrue);
    });

    test('Incomplete data triggers hard cap <= 45 and flags incomplete row', () {
      const incompleteFood = ProductFacts(
        name: 'Obscure Wafer Snack',
        category: ProductCategory.food,
        ingredientsText: '',
      );

      expect(incompleteFood.isDataIncomplete, isTrue);
      final verdict = ScoringService.scoreFood(incompleteFood);
      expect(verdict.score, lessThanOrEqualTo(45));
      expect(verdict.negatives.any((n) => n.id == 'incomplete_data'), isTrue);
    });
  });
}
