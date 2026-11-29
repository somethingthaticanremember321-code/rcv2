import 'package:firebase_analytics/firebase_analytics.dart';

class AnalyticsService {
  static FirebaseAnalytics? get _analytics {
    try {
      return FirebaseAnalytics.instance;
    } catch (_) {
      return null;
    }
  }

  // Screen View Tracking
  static Future<void> logScreenView(String screenName) async {
    try {
      await _analytics?.logScreenView(screenName: screenName);
    } catch (_) {}
  }

  // Scan Events
  static Future<void> logScanStarted() async {
    try {
      await _analytics?.logEvent(name: 'scan_started');
    } catch (_) {}
  }

  static Future<void> logScanSuccess(String productCode) async {
    try {
      await _analytics?.logEvent(
        name: 'scan_success',
        parameters: {'product_code': productCode},
      );
    } catch (_) {}
  }

  static Future<void> logScanFailure(String error) async {
    try {
      await _analytics?.logEvent(
        name: 'scan_failure',
        parameters: {'error_message': error},
      );
    } catch (_) {}
  }

  // Paywall & Purchase Events
  static Future<void> logPaywallShown() async {
    try {
      await _analytics?.logEvent(name: 'paywall_shown');
    } catch (_) {}
  }

  static Future<void> logPurchaseClick(String packageId) async {
    try {
      await _analytics?.logEvent(
        name: 'purchase_click',
        parameters: {'package_id': packageId},
      );
    } catch (_) {}
  }

  static Future<void> logPurchaseComplete(String packageId) async {
    try {
      await _analytics?.logEvent(
        name: 'purchase_complete',
        parameters: {'package_id': packageId},
      );
    } catch (_) {}
  }

  // Notification Events
  static Future<void> logNotificationReceived(String title) async {
    try {
      await _analytics?.logEvent(
        name: 'notification_received',
        parameters: {'title': title},
      );
    } catch (_) {}
  }

  static Future<void> logNotificationOpened(String title) async {
    try {
      await _analytics?.logEvent(
        name: 'notification_opened',
        parameters: {'title': title},
      );
    } catch (_) {}
  }

  // Phase 10 Product & Sheet Analytics Events
  static Future<void> logScanResultShown(String barcode, int score) async {
    try {
      await _analytics?.logEvent(
        name: 'scan_result_shown',
        parameters: {'barcode': barcode, 'score': score},
      );
    } catch (_) {}
  }

  static Future<void> logSheetExpanded(String barcode) async {
    try {
      await _analytics?.logEvent(
        name: 'sheet_expanded',
        parameters: {'barcode': barcode},
      );
    } catch (_) {}
  }

  static Future<void> logRowDetailOpened(String rowId) async {
    try {
      await _analytics?.logEvent(
        name: 'row_detail_opened',
        parameters: {'row_id': rowId},
      );
    } catch (_) {}
  }

  static Future<void> logAlternativeTapped(String altName) async {
    try {
      await _analytics?.logEvent(
        name: 'alternative_tapped',
        parameters: {'alt_name': altName},
      );
    } catch (_) {}
  }

  static Future<void> logAlternativeFindOnlineTapped(String altName) async {
    try {
      await _analytics?.logEvent(
        name: 'alternative_find_online_tapped',
        parameters: {'alt_name': altName},
      );
    } catch (_) {}
  }

  static Future<void> logCategoryCorrected(String barcode, String newCategory) async {
    try {
      await _analytics?.logEvent(
        name: 'category_corrected',
        parameters: {'barcode': barcode, 'new_category': newCategory},
      );
    } catch (_) {}
  }

  static Future<void> logRoastToggleChanged(bool enabled) async {
    try {
      await _analytics?.logEvent(
        name: 'roast_toggle_changed',
        parameters: {'enabled': enabled ? 1 : 0},
      );
    } catch (_) {}
  }

  // Custom App Events
  static Future<void> logEvent(String name, {Map<String, Object>? parameters}) async {
    try {
      await _analytics?.logEvent(name: name, parameters: parameters);
    } catch (_) {}
  }
}
