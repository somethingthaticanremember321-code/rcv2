import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:yuck/models/cached_product.dart';
import 'package:yuck/models/product_facts.dart';
import 'package:yuck/models/product_verdict.dart';
import 'package:yuck/providers/user_provider.dart';
import 'package:yuck/services/label_ocr_service.dart';
import 'package:yuck/services/quota_secure_store.dart';
import 'package:yuck/services/scan_controller.dart';
import 'package:yuck/services/usage_service.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('yuck_ctrl_ocr_test_');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(CachedProductAdapter());
    }
    await Hive.openBox('settings');
    await Hive.openBox('barcode_db');
    UsageService.setSecureStoreForTest(InMemoryQuotaSecureStore());
    await UsageService.resetForTest();
    await UsageService.init();
  });

  tearDown(() async {
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('ScanController OCR & anti-flicker transitions', () {
    test('beginLabelCapture and cancelLabelCapture toggle capturingLabel cleanly',
        () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(scanControllerProvider.notifier);
      final facts = ProductFacts(
        name: 'Incomplete Serum',
        barcode: '1234567890123',
        category: ProductCategory.cosmetic,
      );
      const verdict = ProductVerdict(
        score: 60,
        verdict: Verdict.poor,
        negatives: [],
        positives: [],
        overview: 'Needs label.',
        alternatives: [],
      );

      notifier.state = ScanState(
        status: ScanStatus.needsLabelScan,
        barcode: facts.barcode,
        facts: facts,
        verdict: verdict,
      );

      notifier.beginLabelCapture();
      expect(container.read(scanControllerProvider).status,
          ScanStatus.capturingLabel);

      notifier.cancelLabelCapture();
      expect(container.read(scanControllerProvider).status,
          ScanStatus.needsLabelScan);

      notifier.reset();
      expect(container.read(scanControllerProvider).status, ScanStatus.idle);
    });

    test('enrichWithLabelOCR populates cosmeticIngredients and food nutrition/additives',
        () async {
      final container = ProviderContainer(
        overrides: [
          languageProvider.overrideWith((ref) => 'en'),
          userPlanProvider.overrideWith((ref) => UserPlan.free),
        ],
      );
      addTearDown(container.dispose);
      final notifier = container.read(scanControllerProvider.notifier);

      // 1. Cosmetic OCR enrichment
      final cosmeticBase = ProductFacts(
        name: 'Hydrating Cleanser',
        barcode: '5551112223334',
        category: ProductCategory.cosmetic,
        sources: const {'db': FactSource.database},
      );
      notifier.state = ScanState(
        status: ScanStatus.capturingLabel,
        barcode: cosmeticBase.barcode,
        facts: cosmeticBase,
        verdict: const ProductVerdict(
          score: 50,
          verdict: Verdict.poor,
          negatives: [],
          positives: [],
          overview: 'Partial',
          alternatives: [],
          isCosmetic: true,
        ),
      );

      await notifier.enrichWithLabelOCR(
        cosmeticBase.barcode,
        const LabelOcrResult(
          rawText: 'Ingredients: Aqua, Glycerin, Sodium Lauryl Sulfate, Parfum',
          ingredients: 'Aqua, Glycerin, Sodium Lauryl Sulfate, Parfum',
          hasData: true,
          hasCrucialDetails: true,
        ),
        cosmeticBase,
      );

      final afterCosmetic = container.read(scanControllerProvider);
      expect(afterCosmetic.facts, isNotNull);
      expect(afterCosmetic.facts!.cosmeticIngredients.length, 4);
      expect(afterCosmetic.facts!.sources['label_ocr'], FactSource.label);
      expect(afterCosmetic.status,
          anyOf(ScanStatus.scored, ScanStatus.enriched));

      // 2. Food OCR enrichment
      final foodBase = ProductFacts(
        name: 'Berry Soda',
        barcode: '5551112229999',
        category: ProductCategory.food,
        sources: const {'db': FactSource.database},
      );
      await notifier.enrichWithLabelOCR(
        foodBase.barcode,
        const LabelOcrResult(
          rawText: 'Ingredients: Carbonated Water, Sugar, Citric Acid (E330)',
          ingredients: 'Carbonated Water, Sugar, Citric Acid (E330)',
          nutrition: NutritionPer100(kcal: 42, sugarG: 10.6),
          hasData: true,
          hasCrucialDetails: true,
        ),
        foodBase,
      );

      final afterFood = container.read(scanControllerProvider);
      expect(afterFood.facts?.nutrition?.sugarG, 10.6);
      expect(afterFood.facts?.sources['label_ocr'], FactSource.label);
    });

    test('retryPendingAfterAdGrant retries blocked barcode after ad grant',
        () async {
      for (int i = 1; i <= 5; i++) {
        await UsageService.incrementScanCount(barcode: 'spent_$i');
      }

      // Put instant cached product in Hive barcode_db so lookupBarcode resolves locally.
      await Hive.box('barcode_db').put(
        '0000000000001',
        CachedProduct(
          barcode: '0000000000001',
          name: 'Organic Honey',
          timestampMs: DateTime.now().millisecondsSinceEpoch,
        ),
      );

      final container = ProviderContainer(
        overrides: [
          languageProvider.overrideWith((ref) => 'en'),
          userPlanProvider.overrideWith((ref) => UserPlan.free),
        ],
      );
      addTearDown(container.dispose);
      final notifier = container.read(scanControllerProvider.notifier);

      await notifier.scanBarcode('0000000000001');
      expect(
          container.read(scanControllerProvider).status, ScanStatus.outOfScans);

      expect(await UsageService.grantAdRewardScan(), isTrue);
      final retried = await notifier.retryPendingAfterAdGrant();
      expect(retried, isTrue);

      final resolved = container.read(scanControllerProvider);
      expect(resolved.status, isNot(ScanStatus.outOfScans));
      expect(resolved.barcode, '0000000000001');
    });
  });
}
