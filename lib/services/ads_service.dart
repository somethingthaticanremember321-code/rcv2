import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'usage_service.dart';

enum AdLoadState { idle, loading, ready, unavailable }

class AdsService {
  static RewardedAd? _rewardedAd;
  static bool _isAdLoaded = false;
  static bool _isLoading = false;
  static int _retryAttempts = 0;
  static Timer? _retryTimer;
  static const int _maxRetryAttempts = 5;

  static final ValueNotifier<AdLoadState> stateNotifier = ValueNotifier<AdLoadState>(AdLoadState.idle);

  // Production Ad Unit IDs from AdMob dashboard:
  static const String _prodAndroidAdUnitId = String.fromEnvironment(
    'ADMOB_REWARDED_ANDROID',
    defaultValue: 'ca-app-pub-7017469550816225/8930908344',
  );
  static const String _prodIosAdUnitId = String.fromEnvironment('ADMOB_REWARDED_IOS', defaultValue: '');

  static String get _adUnitId {
    if (Platform.isAndroid && _prodAndroidAdUnitId.isNotEmpty) {
      return _prodAndroidAdUnitId;
    } else if (Platform.isIOS && _prodIosAdUnitId.isNotEmpty) {
      return _prodIosAdUnitId;
    }
    return Platform.isAndroid
        ? 'ca-app-pub-3940256099942544/5224354917'
        : 'ca-app-pub-3940256099942544/1712485313';
  }

  static bool get isAdReady => _isAdLoaded && _rewardedAd != null;
  static bool get isLoading => _isLoading;

  static bool get _isAdsDisabledOnPlatform => !kIsWeb && Platform.isIOS;

  static Future<void> initialize({bool shouldPreload = true}) async {
    if (_isAdsDisabledOnPlatform) {
      stateNotifier.value = AdLoadState.idle;
      return;
    }
    await MobileAds.instance.initialize();
    if (shouldPreload && UsageService.canWatchAdForScan()) {
      _loadRewardedAd();
    } else {
      stateNotifier.value = AdLoadState.idle;
    }
  }

  static void preloadIfEligible({required bool isPro}) {
    if (_isAdsDisabledOnPlatform || isPro || !UsageService.canWatchAdForScan()) {
      disposeAd();
      return;
    }
    if (!isAdReady && !_isLoading) {
      _loadRewardedAd();
    }
  }

  static void retryLoad() {
    if (_isAdsDisabledOnPlatform || !UsageService.canWatchAdForScan()) {
      disposeAd();
      return;
    }
    _retryAttempts = 0;
    _retryTimer?.cancel();
    _loadRewardedAd();
  }

  static void disposeAd() {
    _retryTimer?.cancel();
    _retryTimer = null;
    _rewardedAd?.dispose();
    _rewardedAd = null;
    _isAdLoaded = false;
    _isLoading = false;
    stateNotifier.value = AdLoadState.idle;
  }

  static void _loadRewardedAd() {
    if (_isLoading || isAdReady) return;
    if (!UsageService.canWatchAdForScan()) {
      disposeAd();
      return;
    }

    _isLoading = true;
    stateNotifier.value = AdLoadState.loading;

    RewardedAd.load(
      adUnitId: _adUnitId,
      request: AdRequest(nonPersonalizedAds: Platform.isIOS),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          debugPrint('AdsService: RewardedAd loaded.');
          _rewardedAd = ad;
          _isAdLoaded = true;
          _isLoading = false;
          _retryAttempts = 0;
          stateNotifier.value = AdLoadState.ready;
        },
        onAdFailedToLoad: (LoadAdError error) {
          debugPrint('AdsService: RewardedAd failed to load: $error');
          _rewardedAd = null;
          _isAdLoaded = false;
          _isLoading = false;

          if (_retryAttempts < _maxRetryAttempts && UsageService.canWatchAdForScan()) {
            final delaySeconds = 10 * (1 << _retryAttempts); // 10, 20, 40, 80, 160s
            _retryAttempts++;
            stateNotifier.value = AdLoadState.loading;
            _retryTimer?.cancel();
            _retryTimer = Timer(Duration(seconds: delaySeconds), _loadRewardedAd);
          } else {
            stateNotifier.value = AdLoadState.unavailable;
          }
        },
      ),
    );
  }

  static void showRewardedAd({
    required Future<void> Function() onRewardEarned,
    required VoidCallback onAdClosed,
    VoidCallback? onAdFailed,
  }) {
    if (_rewardedAd == null) {
      debugPrint('AdsService: Warning: attempt to show rewarded before loaded.');
      if (onAdFailed != null) {
        onAdFailed();
      } else {
        onAdClosed();
      }
      return;
    }

    final adToShow = _rewardedAd!;
    _rewardedAd = null;
    _isAdLoaded = false;

    adToShow.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) => debugPrint('AdsService: ad showed.'),
      onAdDismissedFullScreenContent: (ad) {
        debugPrint('AdsService: ad dismissed.');
        ad.dispose();
        if (UsageService.canWatchAdForScan()) {
          _loadRewardedAd();
        } else {
          stateNotifier.value = AdLoadState.idle;
        }
        onAdClosed();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('AdsService: ad failed to show: $error');
        ad.dispose();
        if (UsageService.canWatchAdForScan()) {
          _loadRewardedAd();
        } else {
          stateNotifier.value = AdLoadState.idle;
        }
        if (onAdFailed != null) {
          onAdFailed();
        } else {
          onAdClosed();
        }
      },
    );

    adToShow.setImmersiveMode(true);
    adToShow.show(
      onUserEarnedReward: (AdWithoutView ad, RewardItem reward) {
        debugPrint('AdsService: User earned reward: ${reward.amount} ${reward.type}');
        onRewardEarned();
      },
    );
  }
}
