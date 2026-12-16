import 'dart:io' show Platform;
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'quota_secure_store.dart';

class UsageService {
  static const String _boxName = 'user_quota';
  static const String _secureAllTimeKey = 'yuck_all_time_scans_completed';
  static const String _secureAdsWatchedKey = 'yuck_ads_watched_count';

  /// First 3 scans are 100% ad-free before hard paywall at scan 4+
  static const int freeInitialScans = 3;

  /// Rewarded ads removed in Batch 2 for faster Pro conversion
  static const int maxRewardedAds = 0;

  /// Total all-time non-Pro scans allowed (3 free, zero ads) before Hard Paywall at scan 4+
  static const int maxAllTimeScans = freeInitialScans + maxRewardedAds;

  static QuotaSecureStore _secureStore = FlutterSecureStorageQuotaStore();

  @visibleForTesting
  static bool? adsSupportedOverrideForTest;

  @visibleForTesting
  static void setSecureStoreForTest(QuotaSecureStore store) {
    _secureStore = store;
  }

  @visibleForTesting
  static Future<void> resetForTest() async {
    _secureStore = InMemoryQuotaSecureStore();
    adsSupportedOverrideForTest = null;
    if (Hive.isBoxOpen(_boxName)) {
      await Hive.box(_boxName).clear();
    }
  }

  static Future<void> init() async {
    final box = Hive.isBoxOpen(_boxName)
        ? Hive.box(_boxName)
        : await Hive.openBox(_boxName);

    final isFirstSetup = !box.containsKey('all_time_scans_completed');
    int hiveAllTime = isFirstSetup
        ? 0
        : ((box.get('all_time_scans_completed', defaultValue: 0) as num).toInt());
    int hiveRemaining = isFirstSetup
        ? freeInitialScans
        : ((box.get('scans_remaining', defaultValue: 0) as num).toInt());

    int hiveAdsWatched;
    if (box.containsKey('ads_watched_count')) {
      hiveAdsWatched = (box.get('ads_watched_count', defaultValue: 0) as num).toInt();
    } else if (isFirstSetup) {
      hiveAdsWatched = 0;
    } else {
      // Deterministic migration for legacy v3.2.8 builds that only tracked all_time_scans_completed
      hiveAdsWatched = (hiveAllTime - freeInitialScans + hiveRemaining).clamp(0, maxRewardedAds);
    }

    // Monotonic sync with Android Keystore mirror (prevents trivial Hive wipe bypass)
    final secureAllTime = await _secureStore.readInt(_secureAllTimeKey) ?? 0;
    final secureAdsWatched = await _secureStore.readInt(_secureAdsWatchedKey) ?? 0;

    final mergedAllTime =
        math.max(hiveAllTime, secureAllTime).clamp(0, maxAllTimeScans);
    final mergedAdsWatched =
        math.max(hiveAdsWatched, secureAdsWatched).clamp(0, maxRewardedAds);

    final maxAllowedRemaining = (maxAllTimeScans - mergedAllTime).clamp(0, maxAllTimeScans);
    final clampedRemaining = hiveRemaining.clamp(0, maxAllowedRemaining);

    await box.put('all_time_scans_completed', mergedAllTime);
    await box.put('ads_watched_count', mergedAdsWatched);
    await box.put('scans_remaining', clampedRemaining);
    if (!box.containsKey('scanned_barcodes')) {
      await box.put('scanned_barcodes', <String>[]);
    }

    if (mergedAllTime > secureAllTime) {
      await _secureStore.writeInt(_secureAllTimeKey, mergedAllTime);
    }
    if (mergedAdsWatched > secureAdsWatched) {
      await _secureStore.writeInt(_secureAdsWatchedKey, mergedAdsWatched);
    }
  }

  static Box get _box => Hive.box(_boxName);

  static List<String> _getUnlockedBarcodes() {
    if (!Hive.isBoxOpen(_boxName)) return const [];
    final raw = _box.get('scanned_barcodes', defaultValue: const <String>[]);
    if (raw is List) {
      return raw.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
    }
    return const [];
  }

  /// Total scans completed by this user across their lifetime (capped at [maxAllTimeScans])
  static int getAllTimeScansCompleted() {
    if (!Hive.isBoxOpen(_boxName)) return 0;
    return (_box.get('all_time_scans_completed', defaultValue: 0) as num)
        .toInt()
        .clamp(0, maxAllTimeScans);
  }

  /// Number of rewarded ads already watched across the user's lifetime (0)
  static int getAdsWatchedCount() {
    if (maxRewardedAds <= 0 || !Hive.isBoxOpen(_boxName)) return 0;
    return (_box.get('ads_watched_count', defaultValue: 0) as num).toInt().clamp(0, maxRewardedAds);
  }

  /// Rewarded ads still available before the Hard Paywall
  static int getRemainingAds() {
    if (maxRewardedAds <= 0) return 0;
    return (maxRewardedAds - getAdsWatchedCount()).clamp(0, maxRewardedAds);
  }

  /// Scans currently available without watching an ad
  static int getRemainingScans(bool isPro) {
    if (isPro) return 999;
    if (!Hive.isBoxOpen(_boxName)) return freeInitialScans;
    final raw = (_box.get('scans_remaining', defaultValue: freeInitialScans) as num).toInt();
    final maxAllowed = (maxAllTimeScans - getAllTimeScansCompleted()).clamp(0, maxAllTimeScans);
    return raw.clamp(0, maxAllowed);
  }

  /// User can scan if they are Pro, OR re-scanning an already-unlocked barcode,
  /// OR they have remaining scans AND have not reached the 10-scan hard paywall.
  static bool canScan(bool isPro, {String? barcode}) {
    if (isPro) return true;
    final cleanBarcode = barcode?.trim() ?? '';
    if (cleanBarcode.isNotEmpty && _getUnlockedBarcodes().contains(cleanBarcode)) {
      return true;
    }
    final allTime = getAllTimeScansCompleted();
    if (allTime >= maxAllTimeScans) {
      return false; // Hard paywall reached!
    }
    return getRemainingScans(isPro) > 0;
  }

  /// Records a scan. Deduplicates already-unlocked barcodes (up to 10 unique barcodes).
  static Future<bool> incrementScanCount({String? barcode}) async {
    if (!Hive.isBoxOpen(_boxName)) {
      await init();
    }
    final cleanBarcode = barcode?.trim() ?? '';
    final unlocked = List<String>.from(_getUnlockedBarcodes());
    if (cleanBarcode.isNotEmpty && unlocked.contains(cleanBarcode)) {
      return false;
    }

    final allTime = getAllTimeScansCompleted();
    final newAllTime = allTime + 1;
    await _box.put('all_time_scans_completed', newAllTime);
    await _secureStore.writeInt(_secureAllTimeKey, newAllTime);

    if (cleanBarcode.isNotEmpty && unlocked.length < maxAllTimeScans) {
      unlocked.add(cleanBarcode);
      await _box.put('scanned_barcodes', unlocked);
    }

    final current = (_box.get('scans_remaining', defaultValue: freeInitialScans) as num).toInt();
    if (current > 0) {
      await _box.put('scans_remaining', current - 1);
      return true;
    }
    return false;
  }

  /// Rewarded ads SDK is removed across platforms; users receive 5 clean ad-free
  /// starter scans then upgrade cleanly to Pro / Free Trial without broken ad prompts.
  static bool get adsSupportedOnPlatform => adsSupportedOverrideForTest ?? false;

  /// Eligible to watch an ad ONLY on supported platforms when out of scans (`remaining == 0`),
  /// `adsWatched < 5`, AND `(allTime + balance) < 10`.
  /// Prevents ad stockpiling above the 10-scan lifetime ceiling.
  static bool canWatchAdForScan() {
    if (!adsSupportedOnPlatform) return false;
    final allTime = getAllTimeScansCompleted();
    final remaining = getRemainingScans(false);
    final adsWatched = getAdsWatchedCount();
    return remaining == 0 &&
        adsWatched < maxRewardedAds &&
        (allTime + remaining) < maxAllTimeScans;
  }

  /// Grants 1 scan after watching a rewarded ad (strictly capped at 5 ads / 10 scans).
  static Future<bool> grantAdRewardScan() async {
    if (!Hive.isBoxOpen(_boxName)) {
      await init();
    }
    if (!canWatchAdForScan()) {
      return false;
    }

    final newAdsWatched = getAdsWatchedCount() + 1;
    final currentScans = getRemainingScans(false);
    final newScans = currentScans + 1;

    await _box.put('ads_watched_count', newAdsWatched);
    await _box.put('scans_remaining', newScans);
    await _secureStore.writeInt(_secureAdsWatchedKey, newAdsWatched);
    return true;
  }
}
