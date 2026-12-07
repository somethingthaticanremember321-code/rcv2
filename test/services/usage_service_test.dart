import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yuck/services/quota_secure_store.dart';
import 'package:yuck/services/usage_service.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  late Directory tempDir;
  late InMemoryQuotaSecureStore secureStore;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('yuck_usage_test_');
    Hive.init(tempDir.path);
    secureStore = InMemoryQuotaSecureStore();
    UsageService.setSecureStoreForTest(secureStore);
    await UsageService.resetForTest();
    await UsageService.init();
  });

  tearDown(() async {
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('UsageService 5 free + 5 ad + hard paywall rules', () {
    test('grants 5 free scans initially and deduplicates re-scans of unlocked barcodes',
        () async {
      expect(UsageService.getRemainingScans(false), 5);
      expect(UsageService.canWatchAdForScan(), isFalse);

      for (int i = 1; i <= 5; i++) {
        final barcode = '000000000000$i';
        expect(UsageService.canScan(false, barcode: barcode), isTrue);
        final incremented = await UsageService.incrementScanCount(barcode: barcode);
        expect(incremented, isTrue);
      }

      expect(UsageService.getRemainingScans(false), 0);
      expect(UsageService.getAllTimeScansCompleted(), 5);
      expect(UsageService.canScan(false, barcode: '9999999999999'), isFalse);

      // Re-scanning an already unlocked barcode stays free and does not consume quota.
      expect(UsageService.canScan(false, barcode: '0000000000003'), isTrue);
      final rescanConsumed = await UsageService.incrementScanCount(
        barcode: '0000000000003',
      );
      expect(rescanConsumed, isFalse);
      expect(UsageService.getAllTimeScansCompleted(), 5);
    });

    test('disables rewarded ads cleanly on runtime platforms without AdMob SDK', () {
      expect(UsageService.adsSupportedOnPlatform, isFalse);
      expect(UsageService.canWatchAdForScan(), isFalse);
    });

    test('caps rewarded ads strictly at 5 and blocks ad stockpiling', () async {
      UsageService.adsSupportedOverrideForTest = true;
      for (int i = 1; i <= 5; i++) {
        await UsageService.incrementScanCount(barcode: 'free_$i');
      }

      expect(UsageService.canWatchAdForScan(), isTrue);
      expect(UsageService.getRemainingAds(), 5);

      for (int ad = 1; ad <= 5; ad++) {
        // Grant 1 scan via ad.
        final granted = await UsageService.grantAdRewardScan();
        expect(granted, isTrue);
        expect(UsageService.getAdsWatchedCount(), ad);

        // Cannot stockpile another ad while 1 scan is still unused.
        expect(UsageService.canWatchAdForScan(), isFalse);
        expect(await UsageService.grantAdRewardScan(), isFalse);

        // Consume that rewarded scan.
        expect(UsageService.canScan(false, barcode: 'ad_$ad'), isTrue);
        await UsageService.incrementScanCount(barcode: 'ad_$ad');
      }

      // Scan 11+ hits hard paywall with zero ads remaining.
      expect(UsageService.getAllTimeScansCompleted(), 10);
      expect(UsageService.getAdsWatchedCount(), 5);
      expect(UsageService.getRemainingAds(), 0);
      expect(UsageService.canWatchAdForScan(), isFalse);
      expect(await UsageService.grantAdRewardScan(), isFalse);
      expect(UsageService.canScan(false, barcode: 'scan_11'), isFalse);
    });

    test('migrates legacy users fairly based on all_time_scans_completed',
        () async {
      UsageService.adsSupportedOverrideForTest = true;
      // Legacy user with 7 scans completed and no ads_watched_count key.
      final box = Hive.box('user_quota');
      await box.clear();
      await box.put('all_time_scans_completed', 7);
      await box.put('scans_remaining', 0);
      UsageService.setSecureStoreForTest(InMemoryQuotaSecureStore());
      await UsageService.init();

      expect(UsageService.getAllTimeScansCompleted(), 7);
      expect(UsageService.getAdsWatchedCount(), 2);
      expect(UsageService.getRemainingAds(), 3);
      expect(UsageService.canWatchAdForScan(), isTrue);

      // Legacy user with >= 10 scans clamps at ceiling and disables ads.
      await box.clear();
      await box.put('all_time_scans_completed', 15);
      await box.put('scans_remaining', 0);
      UsageService.setSecureStoreForTest(InMemoryQuotaSecureStore());
      await UsageService.init();

      expect(UsageService.getAllTimeScansCompleted(), 10);
      expect(UsageService.getAdsWatchedCount(), 5);
      expect(UsageService.getRemainingAds(), 0);
      expect(UsageService.canWatchAdForScan(), isFalse);
    });

    test('restores monotonic ceiling from Keystore if Hive data is wiped',
        () async {
      UsageService.adsSupportedOverrideForTest = true;
      for (int i = 1; i <= 5; i++) {
        await UsageService.incrementScanCount(barcode: 'b_$i');
      }
      await UsageService.grantAdRewardScan();
      await UsageService.incrementScanCount(barcode: 'b_6');
      await UsageService.grantAdRewardScan();
      await UsageService.incrementScanCount(barcode: 'b_7');

      // Simulate attacker deleting Hive quota box on disk while Keystore persists.
      await Hive.box('user_quota').clear();
      await UsageService.init();

      expect(UsageService.getAllTimeScansCompleted(), 7);
      expect(UsageService.getAdsWatchedCount(), 2);
      expect(UsageService.getRemainingAds(), 3);
    });

    test('Pro users bypass scan limits cleanly', () {
      expect(UsageService.canScan(true, barcode: 'anything'), isTrue);
      expect(UsageService.getRemainingScans(true), 999);
    });
  });
}
