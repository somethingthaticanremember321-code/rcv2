import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:yuck/services/quota_secure_store.dart';
import 'package:yuck/services/usage_service.dart';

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

  group('UsageService 3 free scans + hard paywall rules', () {
    test(
        'grants 3 free scans initially, deduplicates re-scans, and locks scan 4+',
        () async {
      expect(UsageService.freeInitialScans, 3);
      expect(UsageService.maxRewardedAds, 0);
      expect(UsageService.maxAllTimeScans, 3);
      expect(UsageService.getRemainingScans(false), 3);
      expect(UsageService.canWatchAdForScan(), isFalse);

      for (int i = 1; i <= 3; i++) {
        final barcode = '000000000000$i';
        expect(UsageService.canScan(false, barcode: barcode), isTrue);
        final incremented =
            await UsageService.incrementScanCount(barcode: barcode);
        expect(incremented, isTrue);
      }

      expect(UsageService.getRemainingScans(false), 0);
      expect(UsageService.getAllTimeScansCompleted(), 3);
      expect(UsageService.canScan(false, barcode: '9999999999999'), isFalse);

      // Re-scanning an already unlocked barcode stays free and does not consume quota.
      expect(UsageService.canScan(false, barcode: '0000000000002'), isTrue);
      final rescanConsumed = await UsageService.incrementScanCount(
        barcode: '0000000000002',
      );
      expect(rescanConsumed, isFalse);
      expect(UsageService.getAllTimeScansCompleted(), 3);
    });

    test('blocks rewarded ads completely even if test platform override is true',
        () async {
      UsageService.adsSupportedOverrideForTest = true;
      for (int i = 1; i <= 3; i++) {
        await UsageService.incrementScanCount(barcode: 'free_$i');
      }

      expect(UsageService.getRemainingAds(), 0);
      expect(UsageService.getAdsWatchedCount(), 0);
      expect(UsageService.canWatchAdForScan(), isFalse);
      expect(await UsageService.grantAdRewardScan(), isFalse);
      expect(UsageService.canScan(false, barcode: 'scan_4'), isFalse);
    });

    test('clamps legacy users cleanly to 3-scan ceiling', () async {
      final box = Hive.box('user_quota');
      await box.clear();
      await box.put('all_time_scans_completed', 7);
      await box.put('scans_remaining', 0);
      UsageService.setSecureStoreForTest(InMemoryQuotaSecureStore());
      await UsageService.init();

      expect(UsageService.getAllTimeScansCompleted(), 3);
      expect(UsageService.getRemainingScans(false), 0);
      expect(UsageService.getAdsWatchedCount(), 0);
      expect(UsageService.getRemainingAds(), 0);
      expect(UsageService.canWatchAdForScan(), isFalse);
      expect(UsageService.canScan(false, barcode: 'new_scan'), isFalse);
    });

    test('restores monotonic ceiling from Keystore if Hive data is wiped',
        () async {
      await UsageService.incrementScanCount(barcode: 'b_1');
      await UsageService.incrementScanCount(barcode: 'b_2');

      // Simulate attacker deleting Hive quota box on disk while Keystore persists.
      await Hive.box('user_quota').clear();
      await UsageService.init();

      expect(UsageService.getAllTimeScansCompleted(), 2);
      expect(UsageService.getRemainingScans(false), 1);
    });

    test('Pro users bypass scan limits cleanly', () {
      expect(UsageService.canScan(true, barcode: 'anything'), isTrue);
      expect(UsageService.getRemainingScans(true), 999);
    });
  });
}
