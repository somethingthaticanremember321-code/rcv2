import '../providers/user_provider.dart';
import '../models/scan_item.dart';

/// Provides personalized weekly health goals based on the user's HealthProfile.
/// Goals are deterministic per week — same profile = same goal for the week.
class GoalsService {
  /// Returns the current weekly goal for the given health profile.
  /// The goal rotates weekly based on ISO week number.
  static Map<String, dynamic> getCurrentGoal(HealthProfile profile) {
    final goals = _goalsForProfile(profile);
    final weekIndex = _currentWeekNumber() % goals.length;
    return goals[weekIndex];
  }

  /// Calculates progress (0.0 to 1.0) toward the current goal.
  /// Uses scan history from the current ISO week only.
  static double getGoalProgress(
      Map<String, dynamic> goal, List<dynamic> history) {
    final thisWeekScans = _getThisWeekScans(history);
    final type = goal['type'] as String;
    final target = goal['target'] as int;

    if (target <= 0) return 0.0;

    switch (type) {
      case 'scan_count':
        return thisWeekScans.length / target;

      case 'high_score_count':
        final minScore = goal['minScore'] as double? ?? 7.0;
        final count =
            thisWeekScans.where((s) => s.healthScore >= minScore).length;
        return count / target;

      case 'low_nova_count':
        final maxNova = goal['maxNova'] as int? ?? 2;
        final count =
            thisWeekScans.where((s) => s.novaScore <= maxNova).length;
        return count / target;

      case 'clean_scan_count':
        final minScore = goal['minScore'] as double? ?? 8.0;
        final count =
            thisWeekScans.where((s) => s.healthScore >= minScore).length;
        return count / target;

      default:
        return thisWeekScans.length / target;
    }
  }

  /// Get scans from the current ISO week.
  static List<ScanItem> _getThisWeekScans(List<dynamic> history) {
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final weekStartDate =
        DateTime(weekStart.year, weekStart.month, weekStart.day);

    return history
        .whereType<ScanItem>()
        .where((s) => s.timestamp.isAfter(weekStartDate))
        .toList();
  }

  static int _currentWeekNumber() {
    final now = DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays + 1;
    return ((dayOfYear - now.weekday + 10) / 7).floor();
  }

  // ── Profile-Specific Goals ──────────────────────────────────────────────

  static List<Map<String, dynamic>> _goalsForProfile(HealthProfile profile) {
    switch (profile) {
      case HealthProfile.diabetes:
        return [
          {
            'name': 'Sugar Patrol',
            'description': 'Scan 3 products and find ones with low sugar impact',
            'type': 'scan_count',
            'target': 3,
          },
          {
            'name': 'Clean Score Hunt',
            'description': 'Find 2 products scoring 7+ this week',
            'type': 'high_score_count',
            'target': 2,
            'minScore': 7.0,
          },
          {
            'name': 'Label Detective',
            'description': 'Scan 5 products to check their ingredients',
            'type': 'scan_count',
            'target': 5,
          },
        ];

      case HealthProfile.weight:
        return [
          {
            'name': 'Clean Fuel Hunter',
            'description': 'Find 2 whole-food products with zero inflammatory seed oils',
            'type': 'clean_scan_count',
            'target': 2,
            'minScore': 8.0,
          },
          {
            'name': 'Clean Eating Week',
            'description': 'Find 3 products scoring 8+ this week',
            'type': 'high_score_count',
            'target': 3,
            'minScore': 8.0,
          },
          {
            'name': 'Scan Sprint',
            'description': 'Scan 5 products this week',
            'type': 'scan_count',
            'target': 5,
          },
        ];

      case HealthProfile.physicality:
        return [
          {
            'name': 'Fuel Check',
            'description': 'Scan 4 products to verify clean, unadulterated ingredients',
            'type': 'scan_count',
            'target': 4,
          },
          {
            'name': 'Quality Fuel',
            'description': 'Find 3 products scoring 7+ this week',
            'type': 'high_score_count',
            'target': 3,
            'minScore': 7.0,
          },
          {
            'name': 'Whole Food Finder',
            'description': 'Find 2 products with NOVA 1-2 (minimally processed)',
            'type': 'low_nova_count',
            'target': 2,
            'maxNova': 2,
          },
        ];

      case HealthProfile.wellness:
        return [
          {
            'name': 'Weekly Scan',
            'description': 'Scan 3 products this week',
            'type': 'scan_count',
            'target': 3,
          },
          {
            'name': 'Clean Finds',
            'description': 'Find 2 products scoring 8+ this week',
            'type': 'high_score_count',
            'target': 2,
            'minScore': 8.0,
          },
          {
            'name': 'Avoid Ultra-Processed',
            'description': 'Find 3 products with NOVA 1-2 (minimally processed)',
            'type': 'low_nova_count',
            'target': 3,
            'maxNova': 2,
          },
          {
            'name': 'Curious Scanner',
            'description': 'Scan 7 products this week',
            'type': 'scan_count',
            'target': 7,
          },
        ];
    }
  }
}
