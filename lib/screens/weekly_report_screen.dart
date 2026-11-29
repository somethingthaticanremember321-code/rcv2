import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/scan_item.dart';
import '../services/storage_service.dart';
import '../providers/user_provider.dart';
import '../providers/theme_provider.dart';
import '../services/translation_service.dart';
import '../theme/app_theme.dart';
import 'paywall_screen.dart';
import 'package:google_fonts/google_fonts.dart';

class WeeklyReportScreen extends ConsumerWidget {
  const WeeklyReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allHistory = ref.watch(storageProvider);
    final userPlan = ref.watch(userPlanProvider);
    final hasPro = userPlan != UserPlan.free;
    final lang = ref.watch(languageProvider);
    final accent = ref.watch(accentThemeProvider).color;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color ?? (Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black);
    final subTextColor = Theme.of(context).textTheme.bodyMedium?.color ?? (Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.black87);
    final bgColor = AppTheme.getBackgroundColor(context);

    // Build this week's data
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final thisWeek = allHistory
        .where((e) => e.timestamp.isAfter(
            DateTime(weekStart.year, weekStart.month, weekStart.day)))
        .toList();

    // Last week
    final lastWeekStart = weekStart.subtract(const Duration(days: 7));
    final lastWeek = allHistory
        .where((e) =>
            e.timestamp.isAfter(DateTime(
                lastWeekStart.year, lastWeekStart.month, lastWeekStart.day)) &&
            e.timestamp.isBefore(
                DateTime(weekStart.year, weekStart.month, weekStart.day)))
        .toList();

    final thisAvg100 = thisWeek.isEmpty
        ? 0
        : (thisWeek.fold(0, (s, e) => s + (e.score100 > 0 ? e.score100 : (e.healthScore * 10).round())) / thisWeek.length).round();
    final lastAvg100 = lastWeek.isEmpty
        ? 0
        : (lastWeek.fold(0, (s, e) => s + (e.score100 > 0 ? e.score100 : (e.healthScore * 10).round())) / lastWeek.length).round();
    final trend = thisAvg100 - lastAvg100;

    ScanItem? bestItem;
    ScanItem? worstItem;
    if (thisWeek.isNotEmpty) {
      bestItem = thisWeek.reduce((a, b) => (a.score100 > 0 ? a.score100 : (a.healthScore * 10).round()) > (b.score100 > 0 ? b.score100 : (b.healthScore * 10).round()) ? a : b);
      worstItem = thisWeek.reduce((a, b) => (a.score100 > 0 ? a.score100 : (a.healthScore * 10).round()) < (b.score100 > 0 ? b.score100 : (b.healthScore * 10).round()) ? a : b);
    }

    // Most common red flag this week
    final flagCounts = <String, int>{};
    for (final item in thisWeek) {
      final flags = item.aiResult?['red_flags'];
      if (flags is List) {
        for (final f in flags) {
          final name = f is Map ? (f['name'] ?? '').toString() : f.toString();
          if (name.isNotEmpty) {
            flagCounts[name] = (flagCounts[name] ?? 0) + 1;
          }
        }
      }
    }
    String? topFlag;
    if (flagCounts.isNotEmpty) {
      topFlag = flagCounts.entries
          .reduce((a, b) => a.value >= b.value ? a : b)
          .key;
    }

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_rounded, color: textColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(TranslationService.tr(lang, 'weekly_report'),
            style: AppTheme.editorialDisplayStyle(context, fontSize: 22, color: textColor)),
        centerTitle: true,
      ),
      body: !hasPro ? _buildLockedView(context, lang, accent, textColor, subTextColor, isDark) :
          _buildReport(
        context, thisWeek, thisAvg100, lastAvg100, trend, bestItem, worstItem,
        topFlag, accent, textColor, subTextColor, isDark, now,
      ),
    );
  }

  Widget _buildLockedView(BuildContext context, String lang, Color accent, Color textColor,
      Color subTextColor, bool isDark) {
    final surface = isDark ? const Color(0xFF1B1B1F) : Colors.white;
    final divider = AppTheme.getDividerColor(context);
    final activeGreen = isDark ? AppTheme.mintFresh : AppTheme.scoreExcellentTextLight;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: divider),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Editorial sample trend card preview instead of generic lock icon
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.scoreExcellent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.scoreExcellent.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('78 / 100',
                            style: GoogleFonts.outfit(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: activeGreen,
                            )),
                        Text('+9 pts vs last week',
                            style: GoogleFonts.outfit(fontSize: 12, color: subTextColor)),
                      ],
                    ),
                    Icon(Icons.trending_up_rounded, size: 34, color: activeGreen),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Text(
                TranslationService.tr(lang, 'report_pro_preview_title'),
                textAlign: TextAlign.center,
                style: AppTheme.editorialDisplayStyle(context, fontSize: 23, color: textColor),
              ),
              const SizedBox(height: 10),
              Text(
                TranslationService.tr(lang, 'report_pro_preview_sub'),
                style: GoogleFonts.outfit(color: subTextColor, fontSize: 14.5, height: 1.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const PaywallScreen())),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.scoreExcellentTextLight,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(
                    TranslationService.tr(lang, 'upgrade_to_pro'),
                    style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReport(
    BuildContext context,
    List<ScanItem> thisWeek,
    int thisAvg,
    int lastAvg,
    int trend,
    ScanItem? bestItem,
    ScanItem? worstItem,
    String? topFlag,
    Color accent,
    Color textColor,
    Color subTextColor,
    bool isDark,
    DateTime now,
  ) {
    final trendUp = trend >= 0;
    final trendColor = trendUp ? AppTheme.primaryGreen : AppTheme.coralAction;
    final trendIcon = trendUp ? Icons.trending_up_rounded : Icons.trending_down_rounded;

    // Day labels for the week
    final dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final dailyScores = List.generate(7, (i) {
      final day = weekStart.add(Duration(days: i));
      final dayScans = thisWeek.where((e) =>
          e.timestamp.year == day.year &&
          e.timestamp.month == day.month &&
          e.timestamp.day == day.day);
      if (dayScans.isEmpty) return <String, dynamic>{'label': dayLabels[i], 'score': null, 'count': 0};
      final avg = (dayScans.fold(0, (s, e) => s + (e.score100 > 0 ? e.score100 : (e.healthScore * 10).round())) / dayScans.length).round();
      return <String, dynamic>{'label': dayLabels[i], 'score': avg, 'count': dayScans.length};
    });

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Week range label
          Text(
            _weekRangeLabel(now),
            style: GoogleFonts.outfit(color: subTextColor, fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 20),

          // ── Summary cards row ──
          Row(children: [
            Expanded(child: _statCard('Scans', '${thisWeek.length}', Icons.qr_code_scanner_rounded, accent, textColor, subTextColor, isDark)),
            const SizedBox(width: 12),
            Expanded(child: _statCard('Avg Score', thisWeek.isEmpty ? '--' : '$thisAvg', Icons.star_rounded, AppTheme.scoreColor(thisAvg / 10.0, accent), textColor, subTextColor, isDark)),
            const SizedBox(width: 12),
            Expanded(child: _statCard('vs Last Wk', lastAvg == 0 ? '--' : '${trendUp ? '+' : ''}$trend', trendIcon, trendColor, textColor, subTextColor, isDark, iconIsIcon: true)),
          ]),
          const SizedBox(height: 24),

          // ── Daily bar chart ──
          Text('Day-by-Day', style: GoogleFonts.outfit(color: textColor, fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          SizedBox(
            height: 120,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: dailyScores.map((day) {
                final score = day['score'] as int?;
                final label = day['label'] as String;
                final barHeight = score != null ? (score / 100.0) * 80.0 : 4.0;
                final barColor = score != null ? AppTheme.scoreColor(score / 10.0, accent) : Colors.grey.withValues(alpha: 0.2);
                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (score != null)
                      Text('$score',
                          style: GoogleFonts.outfit(color: barColor, fontSize: 10, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 600),
                      width: 28,
                      height: barHeight,
                      decoration: BoxDecoration(
                        color: barColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(label, style: GoogleFonts.outfit(color: subTextColor, fontSize: 10, fontWeight: FontWeight.w600)),
                  ],
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 24),

          // ── Best & Worst ──
          if (bestItem != null) ...[
            _highlightCard('🏆 Best Scan', bestItem.productName, bestItem.score100 > 0 ? bestItem.score100 : (bestItem.healthScore * 10).round(), AppTheme.primaryGreen, textColor, subTextColor, isDark),
            const SizedBox(height: 12),
          ],
          if (worstItem != null && thisWeek.length > 1) ...[
            _highlightCard('⚠️ Watch Out', worstItem.productName, worstItem.score100 > 0 ? worstItem.score100 : (worstItem.healthScore * 10).round(), const Color(0xFFF59E0B), textColor, subTextColor, isDark),
            const SizedBox(height: 12),
          ],

          // ── Most common flag ──
          if (topFlag != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.coralAction.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.coralAction.withValues(alpha: 0.2)),
              ),
              child: Row(children: [
                const Text('🔴', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Most Common Flag', style: GoogleFonts.outfit(color: AppTheme.coralAction, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.6)),
                  const SizedBox(height: 4),
                  Text(topFlag, style: GoogleFonts.outfit(color: textColor, fontSize: 15, fontWeight: FontWeight.w700)),
                ])),
              ]),
            ),
            const SizedBox(height: 12),
          ],

          // ── Smart swap from worst ──
          if (worstItem != null) ...[
            const SizedBox(height: 12),
            Builder(builder: (ctx) {
              final swap = worstItem.aiResult?['smart_swap'] as String?;
              if (swap == null || swap.isEmpty) return const SizedBox();
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: accent.withValues(alpha: 0.2)),
                ),
                child: Row(children: [
                  Icon(Icons.swap_horiz_rounded, color: accent, size: 22),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Smart Swap', style: GoogleFonts.outfit(color: accent, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.6)),
                    const SizedBox(height: 4),
                    Text(swap, style: GoogleFonts.outfit(color: textColor, fontSize: 14, fontWeight: FontWeight.w600, height: 1.4)),
                  ])),
                ]),
              );
            }),
          ],

          // ── Empty state ──
          if (thisWeek.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 60),
                child: Column(children: [
                  const Text('📭', style: TextStyle(fontSize: 48)),
                  const SizedBox(height: 16),
                  Text('No scans this week yet.',
                      style: GoogleFonts.outfit(color: textColor, fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Text('Start scanning to see your weekly insights.',
                      style: GoogleFonts.outfit(color: subTextColor, fontSize: 13)),
                ]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _statCard(String label, String value, dynamic icon, Color color,
      Color textColor, Color subTextColor, bool isDark, {bool iconIsIcon = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardDark : AppTheme.lightSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(children: [
        iconIsIcon
            ? Icon(icon as IconData, color: color, size: 22)
            : Icon(icon as IconData, color: color, size: 22),
        const SizedBox(height: 6),
        Text(value, style: GoogleFonts.outfit(color: color, fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(label, style: GoogleFonts.outfit(color: subTextColor, fontSize: 10, fontWeight: FontWeight.w600),
            textAlign: TextAlign.center),
      ]),
    );
  }

  Widget _highlightCard(String label, String name, int score, Color color,
      Color textColor, Color subTextColor, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: GoogleFonts.outfit(color: color, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.6)),
          const SizedBox(height: 4),
          Text(name, style: GoogleFonts.outfit(color: textColor, fontSize: 15, fontWeight: FontWeight.w700)),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text('$score/100',
              style: GoogleFonts.outfit(color: color, fontSize: 15, fontWeight: FontWeight.w800)),
        ),
      ]),
    );
  }

  String _weekRangeLabel(DateTime now) {
    final start = now.subtract(Duration(days: now.weekday - 1));
    final end = start.add(const Duration(days: 6));
    final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    if (start.month == end.month) {
      return '${months[start.month - 1]} ${start.day} – ${end.day}, ${start.year}';
    }
    return '${months[start.month - 1]} ${start.day} – ${months[end.month - 1]} ${end.day}, ${end.year}';
  }
}
