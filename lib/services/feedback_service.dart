import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FeedbackService {
  static const String _settingsBoxName = 'settings';
  static const String _dismissedAtKey = 'feedback_prompt_dismissed_at';
  static const String _submittedAtKey = 'feedback_submitted_at';
  static const String _lastReviewPromptKey = 'last_native_review_prompt_ms';
  static const String _postScan1PaywallKey = 'post_scan1_paywall_shown';
  static const Duration _reviewCooldown = Duration(days: 90);

  static bool shouldShowPostFirstScanPaywall({required bool isPro}) {
    if (isPro) return false;
    final box = _box;
    if (box == null) return false;
    return box.get(_postScan1PaywallKey, defaultValue: false) != true;
  }

  static Future<void> markPostFirstScanPaywallShown() async {
    final box = _box;
    if (box != null) {
      await box.put(_postScan1PaywallKey, true);
    }
  }

  static Box? get _box =>
      Hive.isBoxOpen(_settingsBoxName) ? Hive.box(_settingsBoxName) : null;

  /// Show the casual non-gating feedback card after user has scanned >= 4 products.
  static bool shouldShowCasualPrompt({required int totalScans}) {
    if (totalScans < 4) return false;
    final box = _box;
    if (box == null) return false;
    if (box.containsKey(_submittedAtKey)) return false;
    final dismissedMs = box.get(_dismissedAtKey) as int?;
    if (dismissedMs != null) return false;
    return true;
  }

  static Future<void> dismissCasualPrompt() async {
    final box = _box;
    if (box != null) {
      await box.put(_dismissedAtKey, DateTime.now().millisecondsSinceEpoch);
    }
  }

  /// Positive-moment eligibility for OS native store review sheet (no review gating).
  static bool isNativeReviewEligible({
    required int totalScans,
    int? latestScore,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final hasMilestone = totalScans >= 2 || (latestScore != null && latestScore >= 70);
    if (!hasMilestone) return false;

    final box = _box;
    if (box == null) return false;
    final lastMs = box.get(_lastReviewPromptKey) as int?;
    if (lastMs == null) return true;

    final lastDate = DateTime.fromMillisecondsSinceEpoch(lastMs);
    return current.difference(lastDate) >= _reviewCooldown;
  }

  static Future<void> recordNativeReviewRequested({DateTime? now}) async {
    final box = _box;
    if (box != null) {
      await box.put(
        _lastReviewPromptKey,
        (now ?? DateTime.now()).millisecondsSinceEpoch,
      );
    }
  }

  /// Calls the native Google Play / App Store review sheet safely on positive moments.
  static Future<void> maybePromptNativeReview({
    required int totalScans,
    int? latestScore,
  }) async {
    if (!isNativeReviewEligible(totalScans: totalScans, latestScore: latestScore)) {
      return;
    }
    try {
      final reviewer = InAppReview.instance;
      if (await reviewer.isAvailable()) {
        await recordNativeReviewRequested();
        await reviewer.requestReview();
      }
    } catch (e) {
      debugPrint('FeedbackService: native review prompt skipped: $e');
    }
  }

  /// Direct Settings -> Rate action opening store listing or native sheet.
  static Future<void> openStoreRating() async {
    try {
      final reviewer = InAppReview.instance;
      if (Platform.isIOS) {
        await reviewer.openStoreListing(appStoreId: '6840601343');
      } else {
        await reviewer.openStoreListing();
      }
    } catch (e) {
      debugPrint('FeedbackService: openStoreRating failed: $e');
    }
  }

  /// Submits voluntary product feedback to Supabase (table: `app_feedback`) safely.
  /// Returns `true` when persisted remotely, `false` if queued/offline fallback is needed.
  static Future<bool> submitFeedback({
    required String category,
    required String message,
    required String languageCode,
    required String appVersion,
  }) async {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return false;

    final box = _box;
    if (box != null) {
      await box.put(_submittedAtKey, DateTime.now().millisecondsSinceEpoch);
    }

    try {
      final client = Supabase.instance.client;
      await client.from('app_feedback').insert({
        'category': category,
        'message': trimmed.length > 1200 ? trimmed.substring(0, 1200) : trimmed,
        'language': languageCode,
        'platform': kIsWeb ? 'web' : Platform.operatingSystem,
        'app_version': appVersion,
      });
      return true;
    } catch (e) {
      debugPrint('FeedbackService: remote feedback insert fallback: $e');
      return false;
    }
  }
}
