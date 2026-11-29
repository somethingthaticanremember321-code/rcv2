import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yuck/models/product_facts.dart';
import 'package:yuck/models/product_verdict.dart';
import 'package:yuck/providers/user_provider.dart';
import 'package:yuck/services/scan_controller.dart';

void main() {
  group('Phase 7: ScanController Tests', () {
    test('Initial state is idle with no result', () {
      final container = ProviderContainer(
        overrides: [
          languageProvider.overrideWith((ref) => 'en'),
          userPlanProvider.overrideWith((ref) => UserPlan.pro),
        ],
      );
      addTearDown(container.dispose);

      final state = container.read(scanControllerProvider);
      expect(state.status, equals(ScanStatus.idle));
      expect(state.hasResult, isFalse);
      expect(state.facts, isNull);
      expect(state.verdict, isNull);
    });

    test('reset() returns state to idle', () {
      final container = ProviderContainer(
        overrides: [
          languageProvider.overrideWith((ref) => 'en'),
          userPlanProvider.overrideWith((ref) => UserPlan.pro),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(scanControllerProvider.notifier);
      notifier.reset();

      final state = container.read(scanControllerProvider);
      expect(state.status, equals(ScanStatus.idle));
    });

    test('changeCategory toggles food to cosmetic and re-evaluates score immediately', () async {
      final container = ProviderContainer(
        overrides: [
          languageProvider.overrideWith((ref) => 'en'),
          userPlanProvider.overrideWith((ref) => UserPlan.pro),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(scanControllerProvider.notifier);

      // Manually seed scored food state
      final initialFoodFacts = ProductFacts(
        name: 'Oat Milk Cleanser',
        brand: 'Pure Skin',
        barcode: '123456789012',
        category: ProductCategory.food,
        nutrition: const NutritionPer100(sugarG: 12.0),
        sources: const {'db': FactSource.database},
      );
      const initialVerdict = ProductVerdict(
        score: 65,
        verdict: Verdict.good,
        negatives: [],
        positives: [],
        overview: 'Decent food score.',
        alternatives: [],
      );

      // Seed notifier state
      notifier.state = ScanState(
        status: ScanStatus.scored,
        barcode: '123456789012',
        facts: initialFoodFacts,
        verdict: initialVerdict,
      );

      expect(container.read(scanControllerProvider).facts!.category, equals(ProductCategory.food));

      // User notices it's actually a cleanser! Tap "Wrong type? Change to Beauty"
      await notifier.changeCategory(ProductCategory.cosmetic);

      final updatedState = container.read(scanControllerProvider);
      expect(updatedState.facts!.category, equals(ProductCategory.cosmetic));
      // Re-scored using cosmetic engine
      expect(updatedState.verdict, isNotNull);
      expect(updatedState.verdict!.isCosmetic, isTrue);
    });

    test('ScanState copyWith updates fields correctly', () {
      const state = ScanState(
        status: ScanStatus.idle,
        barcode: '111',
      );

      final updated = state.copyWith(
        status: ScanStatus.lookingUp,
        barcode: '222',
        isOffline: true,
      );

      expect(updated.status, equals(ScanStatus.lookingUp));
      expect(updated.barcode, equals('222'));
      expect(updated.isOffline, isTrue);
      expect(updated.isEnriching, isFalse);
    });
  });
}
