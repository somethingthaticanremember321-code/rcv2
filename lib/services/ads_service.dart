import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'usage_service.dart';

enum AdLoadState { idle, loading, ready, unavailable }

/// Manages rewarded-ad availability for platforms that enable it.
///
/// iOS ships completely ad-free (no Google Mobile Ads SDK linked) to honor
/// zero-ads iOS App Privacy declarations and avoid missing-App-ID init crashes.
class AdsService {
  static final ValueNotifier<AdLoadState> stateNotifier =
      ValueNotifier<AdLoadState>(AdLoadState.idle);

  static bool get isAdReady => false;
  static bool get isLoading => false;

  static bool get _isAdsDisabledOnPlatform => kIsWeb || Platform.isIOS;

  static Future<void> initialize({bool shouldPreload = true}) async {
    if (_isAdsDisabledOnPlatform || !shouldPreload || !UsageService.canWatchAdForScan()) {
      stateNotifier.value = AdLoadState.idle;
      return;
    }
    stateNotifier.value = AdLoadState.unavailable;
  }

  static void preloadIfEligible({required bool isPro}) {
    if (_isAdsDisabledOnPlatform || isPro || !UsageService.canWatchAdForScan()) {
      disposeAd();
      return;
    }
    stateNotifier.value = AdLoadState.unavailable;
  }

  static void retryLoad() {
    if (_isAdsDisabledOnPlatform || !UsageService.canWatchAdForScan()) {
      disposeAd();
      return;
    }
    stateNotifier.value = AdLoadState.unavailable;
  }

  static void disposeAd() {
    stateNotifier.value = AdLoadState.idle;
  }

  static void showRewardedAd({
    required Future<void> Function() onRewardEarned,
    required VoidCallback onAdClosed,
    VoidCallback? onAdFailed,
  }) {
    debugPrint('AdsService: rewarded ads unavailable in this build.');
    if (onAdFailed != null) {
      onAdFailed();
    } else {
      onAdClosed();
    }
  }
}
