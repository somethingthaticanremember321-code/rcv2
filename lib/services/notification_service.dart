import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:flutter_timezone/flutter_timezone.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;
  static Completer<void>? _initCompleter;

  // ── Notification IDs ──────────────────────────────────────────────────────
  static const int _reengagementId    = 1;
  static const int _explorerBadgeId   = 3;
  static const int _inactivity24hId   = 10;
  static const int _inactivity3dId    = 11;
  static const int _winBackId         = 12;
  static const int _streakReminderId  = 13;
  static const int _monthlyReportId   = 14;
  static const int _achievementId     = 15;
  static const int _goalReminderId    = 16;
  static const int _weeklyReportId    = 17;
  static const int _reScanSuggestionId = 20;
  static const int _catchOfTheDayId   = 21;
  static const int _weeklyNudgeId     = 22;
  static const int _streakAtRiskId    = 23;
  static const int _randomNudgeId     = 24;

  // ─── Initialization ───────────────────────────────────────────────────────

  static Future<void> init() async {
    if (_initialized) return;
    if (_initCompleter != null) {
      return _initCompleter!.future;
    }
    final completer = Completer<void>();
    _initCompleter = completer;

    try {
      tz_data.initializeTimeZones();
      try {
        final tzInfo = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('UTC'));
      }

      const androidInit =
          AndroidInitializationSettings('@mipmap/launcher_icon');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      try {
        await _plugin.initialize(
          settings: const InitializationSettings(android: androidInit, iOS: iosInit),
        );
      } catch (e) {
        debugPrint('NotificationService: plugin initialize warning: $e');
      }

      // Request Android permissions for notifications (Android 13+) safely
      try {
        final androidImplementation = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await androidImplementation?.requestNotificationsPermission();
      } catch (e) {
        debugPrint('NotificationService: requestNotificationsPermission ignored safely: $e');
      }

      _initialized = true;
      completer.complete();
      debugPrint('NotificationService: initialized');
    } catch (e, stack) {
      _initCompleter = null; // allow retry if failed
      completer.completeError(e, stack);
      debugPrint('NotificationService: init error: $e');
    }
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────

  static NotificationDetails _details({
    String channelId = 'yuck_general',
    String channelName = 'Yuck! Notifications',
    String channelDesc = 'General Yuck! app notifications',
    Importance importance = Importance.high,
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDesc,
        importance: importance,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(),
    );
  }

  static Future<void> _schedule(int id, String title, String body,
      tz.TZDateTime date, NotificationDetails details,
      {AndroidScheduleMode mode =
          AndroidScheduleMode.inexactAllowWhileIdle,
      DateTimeComponents? matchComponents}) async {
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: date,
      notificationDetails: details,
      androidScheduleMode: mode,
      matchDateTimeComponents: matchComponents,
    );
  }

  // ─── Master Scheduler ─────────────────────────────────────────────────────
  // Called on EVERY cold start so that the cascade is always re-armed.

  static Future<void> scheduleAllReminders({int currentStreak = 0}) async {
    await init();

    // Cancel all variable-schedule notifications before re-arming
    for (final id in [
      _inactivity24hId, _inactivity3dId, _reengagementId,
      _winBackId, _streakAtRiskId, _goalReminderId, _randomNudgeId,
    ]) {
      await _plugin.cancel(id: id);
    }

    debugPrint('NotificationService: Re-arming all reminders (streak=$currentStreak)');

    // ── Inactivity cascade (fires if app not opened again) ──
    await _scheduleInactivity24h();
    await _scheduleInactivity3d();
    await _scheduleReengagement7d();
    await _scheduleWinBack14d();

    // ── Recurring daily notifications (only scheduled once; matchComponents makes them repeat) ──
    await _scheduleDailyStreakReminder(currentStreak);
    await _scheduleStreakAtRisk(currentStreak);
    await _scheduleWeeklyNudge();
    await scheduleWeeklyReport();
    
    // Add a random contextual nudge within the next 24-48 hours
    await _scheduleRandomNudge();

    debugPrint('NotificationService: All reminders re-armed');
  }

  // ─── Inactivity Cascade ───────────────────────────────────────────────────

  static Future<void> _scheduleRandomNudge() async {
    try {
      // Pick a random delay between 12 and 36 hours
      final randomDelayHours = 12 + (DateTime.now().millisecond % 24);
      final date = tz.TZDateTime.now(tz.local).add(Duration(hours: randomDelayHours));
      
      // Ensure it's between 10 AM and 6 PM
      var adjustedDate = date;
      if (adjustedDate.hour < 10) {
        adjustedDate = tz.TZDateTime(tz.local, adjustedDate.year, adjustedDate.month, adjustedDate.day, 10 + (adjustedDate.hour % 8), 0);
      } else if (adjustedDate.hour > 18) {
        adjustedDate = tz.TZDateTime(tz.local, adjustedDate.year, adjustedDate.month, adjustedDate.day + 1, 10 + (adjustedDate.hour % 8), 0);
      }

      await _schedule(
        _randomNudgeId,
        'Grocery shopping today? 🛒',
        'Open Yuck! to check the hidden ingredients before you buy.',
        adjustedDate,
        _details(
          channelId: 'yuck_reengagement',
          channelName: 'Re-engagement Reminders',
          channelDesc: "Helpful reminders when you haven't used Yuck! in a while",
          importance: Importance.defaultImportance,
        ),
      );
      debugPrint('NotificationService: random nudge scheduled for $adjustedDate');
    } catch (e) {
      debugPrint('NotificationService: random nudge failed: $e');
    }
  }

  static Future<void> _scheduleInactivity24h() async {
    try {
      final date = tz.TZDateTime.now(tz.local).add(const Duration(hours: 24));
      await _schedule(
        _inactivity24hId,
        'Quick check-in? 👀',
        "You haven't scanned anything today. Something in your fridge?",
        date,
        _details(
          channelId: 'yuck_reengagement',
          channelName: 'Re-engagement Reminders',
          channelDesc: "Helpful reminders when you haven't used Yuck! in a while",
          importance: Importance.defaultImportance,
        ),
      );
      debugPrint('NotificationService: 24h inactivity scheduled');
    } catch (e) {
      debugPrint('NotificationService: 24h scheduling failed: $e');
    }
  }

  static Future<void> _scheduleInactivity3d() async {
    try {
      final date = tz.TZDateTime.now(tz.local).add(const Duration(days: 3));
      await _schedule(
        _inactivity3dId,
        'Your streak is fading! 💔',
        '3 days without a scan. Open Yuck! to keep your streak alive.',
        date,
        _details(
          channelId: 'yuck_reengagement',
          channelName: 'Re-engagement Reminders',
          channelDesc: "Helpful reminders when you haven't used Yuck! in a while",
        ),
      );
      debugPrint('NotificationService: 3d inactivity scheduled');
    } catch (e) {
      debugPrint('NotificationService: 3d scheduling failed: $e');
    }
  }

  static Future<void> _scheduleReengagement7d() async {
    try {
      final date = tz.TZDateTime.now(tz.local).add(const Duration(days: 7));
      await _schedule(
        _reengagementId,
        'Still here to help you 🥦',
        "Haven't checked a label in a week? Open Yuck! next time you go shopping.",
        date,
        _details(
          channelId: 'yuck_reengagement',
          channelName: 'Re-engagement Reminders',
          channelDesc: "Helpful reminders when you haven't used Yuck! in a while",
          importance: Importance.defaultImportance,
        ),
      );
      debugPrint('NotificationService: 7d re-engagement scheduled');
    } catch (e) {
      debugPrint('NotificationService: 7d re-engagement failed: $e');
    }
  }

  static Future<void> _scheduleWinBack14d() async {
    try {
      final date = tz.TZDateTime.now(tz.local).add(const Duration(days: 14));
      await _schedule(
        _winBackId,
        'We miss you 🥦',
        'Your health goals are still waiting. Scan something — it takes 2 seconds.',
        date,
        _details(
          channelId: 'yuck_reengagement',
          channelName: 'Re-engagement Reminders',
          channelDesc: "Helpful reminders when you haven't used Yuck! in a while",
        ),
      );
      debugPrint('NotificationService: 14d win-back scheduled');
    } catch (e) {
      debugPrint('NotificationService: 14d win-back failed: $e');
    }
  }

  // ─── Daily Streak Reminder (8 PM — recurring) ─────────────────────────────

  static Future<void> _scheduleDailyStreakReminder(int streak) async {
    try {
      await _plugin.cancel(id: _streakReminderId);
      final now = tz.TZDateTime.now(tz.local);
      var date = tz.TZDateTime(tz.local, now.year, now.month, now.day, 20, 0);
      if (date.isBefore(now)) date = date.add(const Duration(days: 1));

      final title = streak >= 7
          ? '🔥 $streak-day streak at stake!'
          : streak > 0
              ? '🔥 Keep your $streak-day streak alive!'
              : 'Start your scan streak today 🎯';
      const body = 'Scan a product before midnight to keep your streak going.';

      await _schedule(
        _streakReminderId,
        title,
        body,
        date,
        _details(
          channelId: 'yuck_streaks',
          channelName: 'Streak Reminders',
          channelDesc: 'Daily reminders to maintain your scanning streak',
        ),
        mode: AndroidScheduleMode.inexactAllowWhileIdle,
        // Repeats every day at the same time
        matchComponents: DateTimeComponents.time,
      );
      debugPrint('NotificationService: daily streak reminder scheduled 20:00 (recurring)');
    } catch (e) {
      debugPrint('NotificationService: streak reminder failed: $e');
    }
  }

  // ─── Streak At-Risk (10 PM — fires daily, reminds if still not scanned) ──

  static Future<void> _scheduleStreakAtRisk(int streak) async {
    if (streak == 0) return;
    try {
      await _plugin.cancel(id: _streakAtRiskId);
      final now = tz.TZDateTime.now(tz.local);
      var date = tz.TZDateTime(tz.local, now.year, now.month, now.day, 22, 0);
      if (date.isBefore(now)) date = date.add(const Duration(days: 1));

      await _schedule(
        _streakAtRiskId,
        '⚠️ Streak ends in 2 hours!',
        'You haven\'t scanned today. Scan anything before midnight to keep your $streak-day streak.',
        date,
        _details(
          channelId: 'yuck_streaks',
          channelName: 'Streak Reminders',
          channelDesc: 'Daily reminders to maintain your scanning streak',
          importance: Importance.max,
        ),
        mode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchComponents: DateTimeComponents.time,
      );
      debugPrint('NotificationService: streak at-risk scheduled 22:00 (recurring)');
    } catch (e) {
      debugPrint('NotificationService: streak at-risk failed: $e');
    }
  }

  // ─── Contextual Smart Notifications ──────────────────────────────────────

  /// Schedule a re-scan suggestion 48 h after a low-score scan.
  static Future<void> scheduleReScanSuggestion(
      String productName, String smartSwap, double score) async {
    await init();
    try {
      await _plugin.cancel(id: _reScanSuggestionId);
      final date = tz.TZDateTime.now(tz.local).add(const Duration(hours: 48));
      final swapText = smartSwap.isNotEmpty ? ' Try $smartSwap next.' : '';
      await _schedule(
        _reScanSuggestionId,
        'A smarter choice awaits 💡',
        '"$productName" scored ${score.toStringAsFixed(1)}/10.$swapText',
        date,
        _details(
          channelId: 'yuck_smart',
          channelName: 'Smart Suggestions',
          channelDesc: 'Personalized scan tips based on your history',
          importance: Importance.defaultImportance,
        ),
      );
      debugPrint('NotificationService: re-scan suggestion scheduled in 48h');
    } catch (e) {
      debugPrint('NotificationService: re-scan suggestion failed: $e');
    }
  }

  /// Schedule a "Catch of the Day" ingredient follow-up 8 h after a scan.
  static Future<void> scheduleCatchOfTheDay(
      String productName, String flagName, String why) async {
    await init();
    try {
      await _plugin.cancel(id: _catchOfTheDayId);
      // Push to 9 AM next day if current time + 8h would land between midnight–8 AM
      final now = tz.TZDateTime.now(tz.local);
      var date = now.add(const Duration(hours: 8));
      if (date.hour < 8) {
        date = tz.TZDateTime(tz.local, date.year, date.month, date.day, 9, 0);
      }

      final shortWhy = why.length > 60 ? '${why.substring(0, 57)}...' : why;
      await _schedule(
        _catchOfTheDayId,
        '🧪 Ingredient catch: $flagName',
        '"$productName" contained $flagName. $shortWhy',
        date,
        _details(
          channelId: 'yuck_smart',
          channelName: 'Smart Suggestions',
          channelDesc: 'Personalized scan tips based on your history',
        ),
      );
      debugPrint('NotificationService: catch-of-the-day scheduled');
    } catch (e) {
      debugPrint('NotificationService: catch-of-the-day failed: $e');
    }
  }

  // ─── Weekly Pattern Nudge (every Sunday 6 PM) ─────────────────────────────

  static Future<void> _scheduleWeeklyNudge() async {
    try {
      await _plugin.cancel(id: _weeklyNudgeId);
      final now = tz.TZDateTime.now(tz.local);
      // Next Sunday at 18:00
      final daysUntilSunday = (7 - now.weekday) % 7;
      var date = tz.TZDateTime(tz.local, now.year, now.month,
          now.day + daysUntilSunday, 18, 0);
      if (date.isBefore(now)) date = date.add(const Duration(days: 7));

      await _schedule(
        _weeklyNudgeId,
        'Your week in review 📊',
        'How clean were your scans this week? Check your health insights.',
        date,
        _details(
          channelId: 'yuck_reports',
          channelName: 'Weekly Reports',
          channelDesc: 'Weekly health scan summary',
        ),
        matchComponents: DateTimeComponents.dayOfWeekAndTime,
      );
      debugPrint('NotificationService: weekly nudge scheduled every Sunday 18:00');
    } catch (e) {
      debugPrint('NotificationService: weekly nudge failed: $e');
    }
  }

  // ─── Weekly Report (PRO — every Sunday 9 AM) ─────────────────────────────

  static Future<void> scheduleWeeklyReport() async {
    await init();
    try {
      await _plugin.cancel(id: _weeklyReportId);
      final now = tz.TZDateTime.now(tz.local);
      final daysUntilSunday = (7 - now.weekday) % 7;
      var date = tz.TZDateTime(tz.local, now.year, now.month,
          now.day + daysUntilSunday, 9, 0);
      if (date.isBefore(now)) date = date.add(const Duration(days: 7));

      await _schedule(
        _weeklyReportId,
        'Your Weekly Health Report is Ready 📊',
        'See what you scanned, your best finds, and what to avoid next week.',
        date,
        _details(
          channelId: 'yuck_reports',
          channelName: 'Weekly Reports',
          channelDesc: 'Weekly health scan summary notifications',
        ),
        matchComponents: DateTimeComponents.dayOfWeekAndTime,
      );
      debugPrint('NotificationService: weekly report scheduled every Sunday 09:00');
    } catch (e) {
      debugPrint('NotificationService: weekly report failed: $e');
    }
  }

  // ─── Monthly Report (1st of month, 10 AM) ────────────────────────────────

  static Future<void> scheduleMonthlyReport() async {
    await init();
    try {
      await _plugin.cancel(id: _monthlyReportId);
      final now = tz.TZDateTime.now(tz.local);
      final nextMonth = now.month == 12
          ? tz.TZDateTime(tz.local, now.year + 1, 1, 10, 0)
          : tz.TZDateTime(tz.local, now.year, now.month + 1, 1, 10, 0);

      await _schedule(
        _monthlyReportId,
        'Your Monthly Health Report is Ready 📊',
        'See how your scanning habits shaped your health this month!',
        nextMonth,
        _details(
          channelId: 'yuck_reports',
          channelName: 'Monthly Reports',
          channelDesc: 'Monthly health scan summary notifications',
        ),
      );
      debugPrint('NotificationService: monthly report scheduled for $nextMonth');
    } catch (e) {
      debugPrint('NotificationService: monthly report failed: $e');
    }
  }

  // ─── Instant Notifications ────────────────────────────────────────────────

  static Future<void> showExplorerBadge(String productName) async {
    await init();
    try {
      await _plugin.show(
        id: _explorerBadgeId,
        title: '🏅 Explorer Badge Earned!',
        body: 'You were one of the first to scan "$productName". Nice find!',
        notificationDetails: _details(
          channelId: 'yuck_badges',
          channelName: 'Achievement Badges',
          channelDesc: 'Notifications for gamification milestones',
        ),
      );
    } catch (e) {
      debugPrint('NotificationService: explorer badge failed: $e');
    }
  }

  static Future<void> showAchievement(String title, String description) async {
    await init();
    try {
      await _plugin.show(
        id: _achievementId,
        title: title,
        body: description,
        notificationDetails: _details(
          channelId: 'yuck_badges',
          channelName: 'Achievement Badges',
          channelDesc: 'Notifications for gamification milestones',
        ),
      );
    } catch (e) {
      debugPrint('NotificationService: achievement failed: $e');
    }
  }

  static Future<void> showGoalComplete(String goalName) async {
    await init();
    try {
      await _plugin.show(
        id: _goalReminderId,
        title: '🎯 Weekly Goal Complete!',
        body: 'You smashed "$goalName"! Check your dashboard for a new goal.',
        notificationDetails: _details(
          channelId: 'yuck_goals',
          channelName: 'Health Goals',
          channelDesc: 'Notifications for health goal progress',
        ),
      );
    } catch (e) {
      debugPrint('NotificationService: goal complete failed: $e');
    }
  }

  // ─── Legacy alias ─────────────────────────────────────────────────────────
  static Future<void> scheduleReengagement() async =>
      scheduleAllReminders();
}
