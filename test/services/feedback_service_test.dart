import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:yuck/services/feedback_service.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('yuck_feedback_test_');
    Hive.init(tempDir.path);
    await Hive.openBox('settings');
  });

  setUp(() async {
    await Hive.box('settings').clear();
  });

  tearDownAll(() async {
    try {
      await Hive.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    } catch (_) {}
  });

  group('FeedbackService compliance & cooldown tests', () {
    test('casual feedback banner stays hidden below 4 scans and appears at 4+ scans', () {
      expect(FeedbackService.shouldShowCasualPrompt(totalScans: 0), isFalse);
      expect(FeedbackService.shouldShowCasualPrompt(totalScans: 3), isFalse);
      expect(FeedbackService.shouldShowCasualPrompt(totalScans: 4), isTrue);
    });

    test('dismissing casual feedback banner suppresses future prompts', () async {
      expect(FeedbackService.shouldShowCasualPrompt(totalScans: 5), isTrue);
      await FeedbackService.dismissCasualPrompt();
      expect(FeedbackService.shouldShowCasualPrompt(totalScans: 12), isFalse);
    });

    test('native store review eligibility waits for scan 2 or >=70 score and enforces 90-day cooldown', () async {
      final now = DateTime(2026, 11, 29, 12, 0);

      // Too early: 1 scan with low score
      expect(
        FeedbackService.isNativeReviewEligible(totalScans: 1, latestScore: 40, now: now),
        isFalse,
      );

      // Happy milestone: high score >= 70
      expect(
        FeedbackService.isNativeReviewEligible(totalScans: 1, latestScore: 82, now: now),
        isTrue,
      );

      // Regular 2nd scan milestone
      expect(
        FeedbackService.isNativeReviewEligible(totalScans: 2, latestScore: 55, now: now),
        isTrue,
      );

      // Post-Scan #1 paywall helper fires once for free users
      expect(FeedbackService.shouldShowPostFirstScanPaywall(isPro: true), isFalse);
      expect(FeedbackService.shouldShowPostFirstScanPaywall(isPro: false), isTrue);
      await FeedbackService.markPostFirstScanPaywallShown();
      expect(FeedbackService.shouldShowPostFirstScanPaywall(isPro: false), isFalse);

      // Mark requested -> respects 90-day cooldown
      await FeedbackService.recordNativeReviewRequested(now: now);
      expect(
        FeedbackService.isNativeReviewEligible(
          totalScans: 10,
          latestScore: 95,
          now: now.add(const Duration(days: 30)),
        ),
        isFalse,
      );

      // Eligible again after 90+ days
      expect(
        FeedbackService.isNativeReviewEligible(
          totalScans: 10,
          latestScore: 95,
          now: now.add(const Duration(days: 91)),
        ),
        isTrue,
      );
    });
  });
}
