import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../providers/user_provider.dart';
import 'ads_service.dart';
import 'analytics_service.dart';

class RevenueCatService {
  static const String _apiKeyAndroid = 'goog_QpNfmiKmBoaInYhxbdlLRQwbUsG';
  // Pass live iOS public key via --dart-define=REVENUECAT_IOS_KEY=appl_...
  static const String _apiKeyIOS = String.fromEnvironment('REVENUECAT_IOS_KEY', defaultValue: '');

  static void Function(UserPlan)? _onPlanSynced;

  static void setOnPlanSynced(void Function(UserPlan) callback) {
    _onPlanSynced = callback;
  }

  /// Initialize RevenueCat. Call once in background startup or before paywall usage.
  static Future<void> initialize() async {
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

      // Listen for real-time customer info changes (renewals, cancellations, etc.)
      Purchases.addCustomerInfoUpdateListener((customerInfo) {
        _syncPlanFromCustomerInfo(customerInfo);
      });

      // Fetch initial subscription state
      try {
        final customerInfo = await Purchases.getCustomerInfo();
        _syncPlanFromCustomerInfo(customerInfo);
      } catch (e) {
        debugPrint('RevenueCat: Error fetching initial customer info: $e');
      }
    }
  }

  /// Check if the user currently has the "pro" entitlement active.
  static Future<bool> isProActive() async {
    try {
      final customerInfo = await Purchases.getCustomerInfo();
      return customerInfo.entitlements.all['pro']?.isActive ?? false;
    } catch (e) {
      debugPrint('RevenueCat: Error checking Pro entitlement: $e');
      return false;
    }
  }

  /// Check if the user currently has the "master" entitlement active.
  static Future<bool> isMasterActive() async {
    try {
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
      final offerings = await Purchases.getOfferings();

      // 1. Try to get the one marked as "Current" in dashboard
      if (offerings.current != null) {
        debugPrint(
            'RevenueCat: Found current offering: ${offerings.current!.identifier}');
        return offerings.current;
      }

      // 2. Fallback: Try to fetch by your specific identifier "default"
      if (offerings.all.containsKey('default')) {
        debugPrint('RevenueCat: Fallback - Found "default" offering');
        return offerings.all['default'];
      }

      // 3. Fallback: Just take the first one available
      if (offerings.all.isNotEmpty) {
        final firstId = offerings.all.keys.first;
        debugPrint(
            'RevenueCat: Fallback - Using first available offering: $firstId');
        return offerings.all[firstId];
      }

      debugPrint(
          'RevenueCat: No offerings found at all. Check Google Play Console Connection.');
      return null;
    } catch (e) {
      debugPrint('RevenueCat: Error fetching offerings: $e');
      return null;
    }
  }

  static bool _isPurchasing = false;

  /// Purchase a specific package. Returns the updated CustomerInfo on success, null if cancelled.
  static Future<CustomerInfo?> purchasePackage(Package package) async {
    if (_isPurchasing) {
      debugPrint('RevenueCat: Purchase already in progress, ignoring duplicate trigger.');
      return null;
    }
    _isPurchasing = true;
    try {
      final result = await Purchases.purchase(PurchaseParams.package(package));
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
      final customerInfo = await Purchases.restorePurchases();
      _syncPlanFromCustomerInfo(customerInfo);
      return customerInfo;
    } catch (e) {
      debugPrint('RevenueCat: Error restoring purchases: $e');
      return null;
    }
  }

  /// Links RevenueCat subscriber identity to the anonymous/authenticated Supabase UID
  /// so server-side webhook/REST entitlement verification can resolve Pro status reliably.
  static Future<void> syncUserIdentity(String? uid) async {
    if (uid == null || uid.trim().isEmpty) return;
    try {
      final result = await Purchases.logIn(uid.trim());
      _syncPlanFromCustomerInfo(result.customerInfo);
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
        customerInfo.entitlements.all['master']?.isActive == true) {
      newPlan = UserPlan.pro;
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
