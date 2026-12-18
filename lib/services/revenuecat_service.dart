import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../providers/user_provider.dart';
import 'ads_service.dart';
import 'analytics_service.dart';
import 'reviewer_access_service.dart';

class RevenueCatService {
  static const String _apiKeyAndroid = 'goog_QpNfmiKmBoaInYhxbdlLRQwbUsG';
  // Pass live iOS public key via --dart-define=REVENUECAT_IOS_KEY=appl_...
  static const String _apiKeyIOS = String.fromEnvironment('REVENUECAT_IOS_KEY', defaultValue: '');

  static void Function(UserPlan)? _onPlanSynced;
  static Future<void>? _initFuture;
  static bool _isConfigured = false;

  static void setOnPlanSynced(void Function(UserPlan) callback) {
    _onPlanSynced = callback;
  }

  /// Ensures RevenueCat SDK is configured exactly once before any billing call runs.
  static Future<void> ensureInitialized() {
    if (_isConfigured) return Future.value();
    return _initFuture ??= _initializeImpl();
  }

  /// Initialize RevenueCat. Safe to call repeatedly; awaits single shared init future.
  static Future<void> initialize() => ensureInitialized();

  static Future<void> _initializeImpl() async {
    try {
      await Purchases.setLogLevel(LogLevel.warn);

      PurchasesConfiguration? configuration;
      if (Platform.isAndroid) {
        configuration = PurchasesConfiguration(_apiKeyAndroid);
      } else if (Platform.isIOS) {
        if (_apiKeyIOS.isNotEmpty) {
          configuration = PurchasesConfiguration(_apiKeyIOS);
        } else {
          debugPrint('RevenueCat: REVENUECAT_IOS_KEY not configured for iOS build.');
        }
      }

      if (configuration != null) {
        await Purchases.configure(configuration);
        _isConfigured = true;

        Purchases.addCustomerInfoUpdateListener((customerInfo) {
          _syncPlanFromCustomerInfo(customerInfo);
        });

        try {
          final customerInfo = await Purchases.getCustomerInfo();
          _syncPlanFromCustomerInfo(customerInfo);
        } catch (e) {
          debugPrint('RevenueCat: Error fetching initial customer info: $e');
        }
      }
    } catch (e) {
      _initFuture = null;
      debugPrint('RevenueCat: Initialize failed: $e');
    }
  }

  /// Check if the user currently has any Pro entitlement active.
  static Future<bool> isProActive() async {
    if (ReviewerAccessService.isReviewerAccessActive()) return true;
    try {
      await ensureInitialized();
      if (!_isConfigured) return false;
      final customerInfo = await Purchases.getCustomerInfo();
      return customerInfo.entitlements.active.isNotEmpty;
    } catch (e) {
      debugPrint('RevenueCat: Error checking Pro entitlement: $e');
      return false;
    }
  }

  /// Check if the user currently has the "master" entitlement active.
  static Future<bool> isMasterActive() async {
    try {
      await ensureInitialized();
      if (!_isConfigured) return false;
      final customerInfo = await Purchases.getCustomerInfo();
      return customerInfo.entitlements.all['master']?.isActive ?? false;
    } catch (e) {
      debugPrint('RevenueCat: Error checking Master entitlement: $e');
      return false;
    }
  }

  /// Fetch the current default offering (monthly, yearly, lifetime packages).
  static Future<Offering?> fetchCurrentOffering() async {
    try {
      await ensureInitialized();
      if (!_isConfigured) return null;
      var offerings = await Purchases.getOfferings();
      Offering? resolved = offerings.current ??
          offerings.all['default'] ??
          (offerings.all.isNotEmpty ? offerings.all.values.first : null);

      if (resolved == null) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        offerings = await Purchases.getOfferings();
        resolved = offerings.current ??
            offerings.all['default'] ??
            (offerings.all.isNotEmpty ? offerings.all.values.first : null);
      }

      if (resolved == null) {
        debugPrint('RevenueCat: No offerings found. Check Play Console / Offering configuration.');
      }
      return resolved;
    } catch (e) {
      debugPrint('RevenueCat: Error fetching offerings: $e');
      return null;
    }
  }

  static bool _isPurchasing = false;

  /// Picks the best Play Billing SubscriptionOption (preferring an active free
  /// trial phase on Android when available across subscriptionOptions).
  static SubscriptionOption? findPreferredSubscriptionOption(StoreProduct product) {
    final def = product.defaultOption;
    if (def != null && def.freePhase != null) return def;
    final opts = product.subscriptionOptions;
    if (opts != null) {
      for (final opt in opts) {
        if (opt.freePhase != null) return opt;
      }
    }
    return def;
  }

  /// Purchase a specific package. Returns the updated CustomerInfo on success, null if cancelled.
  static Future<CustomerInfo?> purchasePackage(Package package) async {
    if (_isPurchasing) {
      debugPrint('RevenueCat: Purchase already in progress, ignoring duplicate trigger.');
      return null;
    }
    _isPurchasing = true;
    try {
      await ensureInitialized();
      final trialOpt = (!kIsWeb && Platform.isAndroid)
          ? findPreferredSubscriptionOption(package.storeProduct)
          : null;
      final params = (trialOpt != null && trialOpt.freePhase != null)
          ? PurchaseParams.subscriptionOption(trialOpt)
          : PurchaseParams.package(package);
      final result = await Purchases.purchase(params);
      final customerInfo = result.customerInfo;
      _syncPlanFromCustomerInfo(customerInfo, logPurchase: true);
      return customerInfo;
    } on PlatformException catch (e) {
      final errorCode = PurchasesErrorHelper.getErrorCode(e);
      if (errorCode == PurchasesErrorCode.purchaseCancelledError) {
        debugPrint('RevenueCat: User cancelled purchase.');
        return null;
      }
      debugPrint('RevenueCat: Purchase PlatformException: $e');
      rethrow;
    } catch (e) {
      debugPrint('RevenueCat: Purchase unexpected error: $e');
      return null;
    } finally {
      _isPurchasing = false;
    }
  }

  /// Restore previous purchases (e.g. after re-install).
  static Future<CustomerInfo?> restorePurchases() async {
    try {
      await ensureInitialized();
      final customerInfo = await Purchases.restorePurchases();
      _syncPlanFromCustomerInfo(customerInfo);
      return customerInfo;
    } catch (e) {
      debugPrint('RevenueCat: Error restoring purchases: $e');
      return null;
    }
  }

  /// Binds optional Supabase UID as a RevenueCat subscriber attribute without
  /// replacing the device's anonymous Play Billing ID (prevents subscription orphaning).
  static Future<void> syncUserIdentity(String? uid) async {
    if (uid == null || uid.trim().isEmpty) return;
    try {
      await ensureInitialized();
      if (!_isConfigured) return;
      await Purchases.setAttributes({'supabase_uid': uid.trim()});
    } catch (e) {
      debugPrint('RevenueCat: syncUserIdentity error: $e');
    }
  }

  /// Syncs the local Hive plan state from RevenueCat CustomerInfo.
  static void _syncPlanFromCustomerInfo(
    CustomerInfo customerInfo, {
    bool logPurchase = false,
  }) {
    var newPlan = UserPlan.free;

    if (customerInfo.entitlements.all['yearly']?.isActive == true) {
      newPlan = UserPlan.yearly;
    } else if (customerInfo.entitlements.all['pro']?.isActive == true ||
        customerInfo.entitlements.all['master']?.isActive == true ||
        customerInfo.entitlements.active.isNotEmpty) {
      newPlan = UserPlan.pro;
    }

    if (ReviewerAccessService.isReviewerAccessActive()) {
      newPlan = UserPlan.yearly;
    }

    if (Hive.isBoxOpen('settings')) {
      final box = Hive.box('settings');
      box.put('userPlan', newPlan.name);
    }
    _onPlanSynced?.call(newPlan);
    debugPrint('RevenueCat: Synced local plan to ${newPlan.name}');
    if (newPlan != UserPlan.free) {
      AdsService.disposeAd();
      if (logPurchase) {
        AnalyticsService.logPurchaseComplete(newPlan.name);
      }
    }
  }
}
