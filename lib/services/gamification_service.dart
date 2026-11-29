import 'package:flutter/widgets.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../models/scan_item.dart';
import 'notification_service.dart';

/// Achievement definition with icon, name, description, and unlock condition.
class Achievement {
  final String id;
  final String name;
  final String emoji;
  final String description;
  final String category; // 'scan', 'streak', 'quality', 'discovery'

  const Achievement({
    required this.id,
    required this.name,
    this.emoji = '',
    required this.description,
    required this.category,
  });
}

/// Handles all gamification logic: weekly scan streaks, Explorer badges,
/// and the full Achievement milestone system.
class GamificationService {
  static const String _boxName = 'settings';
  static const String _streakKey = 'daily_streak';
  static const String _lastDayKey = 'last_scan_day';
  static const String _badgesKey = 'badges';
  static const String _explorerBarcodesKey = 'explorer_barcodes';
  static const String _unlockedAchievementsKey = 'unlocked_achievements';
  static const String _totalScansKey = 'total_scan_count';
  static const String _highScoreCountKey = 'high_score_scan_count';
  static const String _blacklistCatchCountKey = 'blacklist_catch_count';

  // ─── Achievement Definitions ───────────────────────────────────────────────

  static const List<Achievement> allAchievements = [
    // Scan milestones
    Achievement(
      id: 'first_scan',
      name: 'First Scan',
      emoji: '🎯',
      description: 'Complete your first product scan',
      category: 'scan',
    ),
    Achievement(
      id: 'health_detective',
      name: 'Health Detective',
      emoji: '🔍',
      description: 'Scan 10 different products',
      category: 'scan',
    ),
    Achievement(
      id: 'label_reader',
      name: 'Label Reader',
      emoji: '📋',
      description: 'Scan 25 products',
      category: 'scan',
    ),
    Achievement(
      id: 'nutrition_nerd',
      name: 'Nutrition Nerd',
      emoji: '🧪',
      description: 'Scan 50 products',
      category: 'scan',
    ),
    Achievement(
      id: 'scan_centurion',
      name: 'Scan Centurion',
      emoji: '💯',
      description: 'Scan 100 products',
      category: 'scan',
    ),

    // Quality milestones
    Achievement(
      id: 'clean_eater',
      name: 'Clean Eater',
      emoji: '🥗',
      description: 'Find 5 products scoring 8+',
      category: 'quality',
    ),
    Achievement(
      id: 'health_guru',
      name: 'Health Guru',
      emoji: '🧘',
      description: 'Find 15 products scoring 8+',
      category: 'quality',
    ),

    // Streak milestones
    Achievement(
      id: 'streak_starter',
      name: 'Streak Starter',
      emoji: '🔥',
      description: 'Scan every day for 7 days',
      category: 'streak',
    ),
    Achievement(
      id: 'streak_master',
      name: 'Streak Master',
      emoji: '⚡',
      description: 'Scan every day for 30 days',
      category: 'streak',
    ),
    Achievement(
      id: 'streak_legend',
      name: 'Streak Legend',
      emoji: '👑',
      description: 'Scan every day for 60 days',
      category: 'streak',
    ),

    // Discovery milestones
    Achievement(
      id: 'void_warrior',
      name: 'Void List Warrior',
      emoji: '⚔️',
      description: 'Catch 3 blacklisted products',
      category: 'discovery',
    ),
    Achievement(
      id: 'void_guardian',
      name: 'Void List Guardian',
      emoji: '🛡️',
      description: 'Catch 10 blacklisted products',
      category: 'discovery',
    ),
    Achievement(
      id: 'explorer_5',
      name: 'Explorer',
      emoji: '🗺️',
      description: 'Discover 5 unique products',
      category: 'discovery',
    ),
    Achievement(
      id: 'explorer_20',
      name: 'Seasoned Explorer',
      emoji: '🧭',
      description: 'Discover 20 unique products',
      category: 'discovery',
    ),
  ];

  // ─── Getters ───────────────────────────────────────────────────────────────

  /// Returns the current daily scan streak.
  static int get dailyStreak {
    if (!Hive.isBoxOpen(_boxName)) return 0;
    final box = Hive.box(_boxName);
    return box.get(_streakKey, defaultValue: 0) as int;
  }

  /// Alias kept for backward compatibility.
  static int get weeklyStreak => dailyStreak;

  /// Returns true if the user has already scanned today.
  static bool get hasScannedToday {
    if (!Hive.isBoxOpen(_boxName)) return false;
    final box = Hive.box(_boxName);
    final today = _todayStr();
    return box.get(_lastDayKey, defaultValue: '') == today;
  }

  static List<String> get badges {
    final box = Hive.box(_boxName);
    final raw = box.get(_badgesKey);
    if (raw == null) return [];
    return List<String>.from(raw as List);
  }

  static List<String> get unlockedAchievementIds {
    final box = Hive.box(_boxName);
    final raw = box.get(_unlockedAchievementsKey);
    if (raw == null) return [];
    return List<String>.from(raw as List);
  }

  static int get totalScanCount {
    final box = Hive.box(_boxName);
    return box.get(_totalScansKey, defaultValue: 0) as int;
  }

  static int get highScoreCount {
    final box = Hive.box(_boxName);
    return box.get(_highScoreCountKey, defaultValue: 0) as int;
  }

  static int get blacklistCatchCount {
    final box = Hive.box(_boxName);
    return box.get(_blacklistCatchCountKey, defaultValue: 0) as int;
  }

  static List<String> get _scannedBarcodes {
    final box = Hive.box(_boxName);
    final raw = box.get(_explorerBarcodesKey);
    if (raw == null) return [];
    return List<String>.from(raw as List);
  }

  /// Returns the list of Achievement objects the user has unlocked.
  static List<Achievement> get unlockedAchievements {
    final ids = unlockedAchievementIds;
    return allAchievements.where((a) => ids.contains(a.id)).toList();
  }

  /// Returns achievements that are still locked.
  static List<Achievement> get lockedAchievements {
    final ids = unlockedAchievementIds;
    return allAchievements.where((a) => !ids.contains(a.id)).toList();
  }

  /// Returns progress fraction (0.0 to 1.0) for the achievement system.
  static double get achievementProgress {
    if (allAchievements.isEmpty) return 0.0;
    return unlockedAchievementIds.length / allAchievements.length;
  }

  // Returns true if this barcode has never been scanned before across all time.
  static bool isNewExploration(String barcode) {
    if (barcode.isEmpty) return false;
    return !_scannedBarcodes.contains(barcode);
  }

  // ─── Main hook called after every completed scan ─────────────────────────

  /// Call this whenever a new scan result is saved.
  /// [barcode] may be empty for photo/text scans (no Explorer badge in that case).
  /// [healthScore] is used for quality-based achievements.
  static Future<void> onScanCompleted(String barcode, String productName,
      {double healthScore = 0.0}) async {
    try {
      await _incrementTotalScans();
      await _updateDailyStreak();

      if (healthScore >= 8.0) {
        await _incrementHighScoreCount();
      }

      if (barcode.isNotEmpty) {
        await _checkExplorerBadge(barcode, productName);
      }

      // Check all achievement conditions
      await _checkAchievements();
    } catch (e) {
      debugPrint('GamificationService error: $e');
    }
  }

  /// Call this when a blacklisted ingredient is detected.
  static Future<void> onBlacklistCaught() async {
    try {
      final box = Hive.box(_boxName);
      final count = box.get(_blacklistCatchCountKey, defaultValue: 0) as int;
      await box.put(_blacklistCatchCountKey, count + 1);
      await _checkAchievements();
    } catch (e) {
      debugPrint('GamificationService: blacklist count error: $e');
    }
  }

  // ─── Internal Counters ────────────────────────────────────────────────────

  static Future<void> _incrementTotalScans() async {
    final box = Hive.box(_boxName);
    final count = box.get(_totalScansKey, defaultValue: 0) as int;
    await box.put(_totalScansKey, count + 1);
  }

  static Future<void> _incrementHighScoreCount() async {
    final box = Hive.box(_boxName);
    final count = box.get(_highScoreCountKey, defaultValue: 0) as int;
    await box.put(_highScoreCountKey, count + 1);
  }

  // ─── Daily Streak Logic ───────────────────────────────────────────────────

  static String _todayStr() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  static String _yesterdayStr() {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    return '${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';
  }

  static Future<void> _updateDailyStreak() async {
    final box = Hive.box(_boxName);
    final today = _todayStr();
    final yesterday = _yesterdayStr();
    final lastDay = box.get(_lastDayKey, defaultValue: '') as String;

    if (lastDay == today) {
      // Already scanned today — no change.
      return;
    }

    int streak = box.get(_streakKey, defaultValue: 0) as int;

    if (lastDay == yesterday) {
      // Scanned yesterday — extend streak.
      streak++;
    } else {
      // Gap detected — reset.
      streak = 1;
    }

    await box.put(_streakKey, streak);
    await box.put(_lastDayKey, today);
    debugPrint('GamificationService: daily streak updated to $streak');
  }

  // ─── Explorer Badge Logic ─────────────────────────────────────────────────

  static Future<void> _checkExplorerBadge(
      String barcode, String productName) async {
    if (!isNewExploration(barcode)) return;

    // Register the barcode so we never award this again.
    final box = Hive.box(_boxName);
    final barcodes = _scannedBarcodes..add(barcode);
    await box.put(_explorerBarcodesKey, barcodes);

    // Award badge
    final badgeId = 'explorer_${DateTime.now().millisecondsSinceEpoch}';
    final currentBadges = badges..add(badgeId);
    await box.put(_badgesKey, currentBadges);

    // Fire an immediate local notification
    await NotificationService.showExplorerBadge(productName);
    debugPrint('GamificationService: Explorer badge awarded for $productName');
  }

  // ─── Achievement Checker ──────────────────────────────────────────────────

  static Future<void> _checkAchievements() async {
    final box = Hive.box(_boxName);
    final unlocked = unlockedAchievementIds;
    final scans = totalScanCount;
    final streak = weeklyStreak;
    final highScores = highScoreCount;
    final blacklists = blacklistCatchCount;
    final uniqueProducts = _scannedBarcodes.length;

    final newlyUnlocked = <Achievement>[];

    for (final achievement in allAchievements) {
      if (unlocked.contains(achievement.id)) continue;

      bool shouldUnlock = false;

      switch (achievement.id) {
        // Scan milestones
        case 'first_scan':
          shouldUnlock = scans >= 1;
          break;
        case 'health_detective':
          shouldUnlock = scans >= 10;
          break;
        case 'label_reader':
          shouldUnlock = scans >= 25;
          break;
        case 'nutrition_nerd':
          shouldUnlock = scans >= 50;
          break;
        case 'scan_centurion':
          shouldUnlock = scans >= 100;
          break;

        // Quality milestones
        case 'clean_eater':
          shouldUnlock = highScores >= 5;
          break;
        case 'health_guru':
          shouldUnlock = highScores >= 15;
          break;

        // Streak milestones
        case 'streak_starter':
          shouldUnlock = streak >= 7;
          break;
        case 'streak_master':
          shouldUnlock = streak >= 30;
          break;
        case 'streak_legend':
          shouldUnlock = streak >= 60;
          break;

        // Discovery milestones
        case 'void_warrior':
          shouldUnlock = blacklists >= 3;
          break;
        case 'void_guardian':
          shouldUnlock = blacklists >= 10;
          break;
        case 'explorer_5':
          shouldUnlock = uniqueProducts >= 5;
          break;
        case 'explorer_20':
          shouldUnlock = uniqueProducts >= 20;
          break;
      }

      if (shouldUnlock) {
        newlyUnlocked.add(achievement);
      }
    }

    // Persist all newly unlocked achievements
    if (newlyUnlocked.isNotEmpty) {
      final updated = [...unlocked, ...newlyUnlocked.map((a) => a.id)];
      await box.put(_unlockedAchievementsKey, updated);

      // Notify for each new achievement
      for (final achievement in newlyUnlocked) {
        await NotificationService.showAchievement(
          '${achievement.name} Unlocked!',
          achievement.description,
        );
        debugPrint('GamificationService: Achievement unlocked: ${achievement.name}');
      }
    }
  }

  /// Maps an achievement ID to its Phosphor bold icon for UI rendering.
  static IconData iconForAchievement(String id) {
    switch (id) {
      case 'first_scan':
        return PhosphorIcons.target(PhosphorIconsStyle.bold);
      case 'health_detective':
        return PhosphorIcons.magnifyingGlass(PhosphorIconsStyle.bold);
      case 'label_reader':
        return PhosphorIcons.clipboardText(PhosphorIconsStyle.bold);
      case 'nutrition_nerd':
        return PhosphorIcons.flask(PhosphorIconsStyle.bold);
      case 'scan_centurion':
        return PhosphorIcons.medal(PhosphorIconsStyle.bold);
      case 'clean_eater':
        return PhosphorIcons.leaf(PhosphorIconsStyle.bold);
      case 'health_guru':
        return PhosphorIcons.heart(PhosphorIconsStyle.bold);
      case 'streak_starter':
        return PhosphorIcons.fire(PhosphorIconsStyle.bold);
      case 'streak_master':
        return PhosphorIcons.lightning(PhosphorIconsStyle.bold);
      case 'streak_legend':
        return PhosphorIcons.crown(PhosphorIconsStyle.bold);
      case 'void_warrior':
        return PhosphorIcons.sword(PhosphorIconsStyle.bold);
      case 'void_guardian':
        return PhosphorIcons.shieldCheck(PhosphorIconsStyle.bold);
      case 'explorer_5':
        return PhosphorIcons.mapTrifold(PhosphorIconsStyle.bold);
      case 'explorer_20':
        return PhosphorIcons.compass(PhosphorIconsStyle.bold);
      default:
        return PhosphorIcons.trophy(PhosphorIconsStyle.bold);
    }
  }

  /// Pure deterministic letter grade for a 0..100 pantry average score.
  static String gradeForAverage(double avg) {
    if (avg >= 92) return 'A+';
    if (avg >= 85) return 'A';
    if (avg >= 78) return 'B+';
    if (avg >= 70) return 'B';
    if (avg >= 50) return 'C';
    if (avg >= 35) return 'D';
    return 'F';
  }

  /// Pure deterministic count of red flags / flagged additives caught across [history].
  static int countRedFlagsAvoided(List<ScanItem> history) {
    int count = 0;
    for (final item in history) {
      final ai = item.aiResult;
      final redFlags = ai?['red_flags'];
      final flaggedAdditives = ai?['flagged_additives'];
      if (redFlags is List) {
        count += redFlags.length;
      } else if (flaggedAdditives is List) {
        count += flaggedAdditives.length;
      } else {
        final resolvedScore = item.score100 > 0
            ? item.score100
            : (item.healthScore * 10).round();
        if (resolvedScore < 50) {
          count += 1;
        }
      }
    }
    return count < 0 ? 0 : count;
  }
}

