import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:yuck/models/scan_item.dart';
import 'package:yuck/services/gamification_service.dart';

void main() {
  group('GamificationService pure helpers', () {
    test('gradeForAverage maps all threshold boundaries accurately', () {
      expect(GamificationService.gradeForAverage(100), 'A+');
      expect(GamificationService.gradeForAverage(92), 'A+');
      expect(GamificationService.gradeForAverage(91.9), 'A');
      expect(GamificationService.gradeForAverage(85), 'A');
      expect(GamificationService.gradeForAverage(84.9), 'B+');
      expect(GamificationService.gradeForAverage(78), 'B+');
      expect(GamificationService.gradeForAverage(77.9), 'B');
      expect(GamificationService.gradeForAverage(70), 'B');
      expect(GamificationService.gradeForAverage(69.9), 'C');
      expect(GamificationService.gradeForAverage(50), 'C');
      expect(GamificationService.gradeForAverage(49.9), 'D');
      expect(GamificationService.gradeForAverage(35), 'D');
      expect(GamificationService.gradeForAverage(34.9), 'F');
      expect(GamificationService.gradeForAverage(20), 'F');
      expect(GamificationService.gradeForAverage(0), 'F');
    });

    test('countRedFlagsAvoided returns 0 for empty list', () {
      expect(GamificationService.countRedFlagsAvoided(const []), 0);
    });

    test('countRedFlagsAvoided counts aiResult red_flags and flagged_additives lists', () {
      final now = DateTime(2026, 1, 1);
      final scans = [
        ScanItem(
          productName: 'Soda',
          score100: 25,
          timestamp: now,
          aiResult: {
            'red_flags': ['High Sugar', 'Phosphoric Acid', 'Caramel Color'],
          },
        ),
        ScanItem(
          productName: 'Chips',
          score100: 40,
          timestamp: now,
          aiResult: {
            'flagged_additives': ['MSG', 'TBHQ'],
          },
        ),
        ScanItem(
          productName: 'Clean Oats',
          score100: 90,
          timestamp: now,
          aiResult: {
            'red_flags': <String>[],
          },
        ),
      ];

      expect(GamificationService.countRedFlagsAvoided(scans), 5);
    });

    test('countRedFlagsAvoided falls back to score < 50 when flag lists are absent', () {
      final now = DateTime(2026, 1, 1);
      final scans = [
        ScanItem(
          productName: 'Low Score Item',
          score100: 49,
          timestamp: now,
        ),
        ScanItem(
          productName: 'Legacy Low Score Item',
          score100: 0,
          healthScore: 3.5,
          timestamp: now,
        ),
        ScanItem(
          productName: 'Boundary Passing Item',
          score100: 50,
          timestamp: now,
        ),
        ScanItem(
          productName: 'Clean Item',
          score100: 88,
          timestamp: now,
        ),
      ];

      expect(GamificationService.countRedFlagsAvoided(scans), 2);
    });

    test('iconForAchievement returns a valid Phosphor IconData for every achievement', () {
      expect(GamificationService.allAchievements, isNotEmpty);
      for (final achievement in GamificationService.allAchievements) {
        final icon = GamificationService.iconForAchievement(achievement.id);
        expect(icon, isA<IconData>(), reason: 'Missing icon for ${achievement.id}');
        expect(icon.codePoint, isNonZero, reason: 'Invalid icon codePoint for ${achievement.id}');
      }

      expect(
        GamificationService.iconForAchievement('unknown_achievement_id'),
        PhosphorIcons.trophy(PhosphorIconsStyle.bold),
      );
    });
  });
}
