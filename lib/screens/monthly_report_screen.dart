import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../models/scan_item.dart';
import '../providers/theme_provider.dart';
import '../providers/user_provider.dart';
import '../services/gamification_service.dart';
import '../services/storage_service.dart';
import '../services/translation_service.dart';
import '../theme/app_theme.dart';
import 'paywall_screen.dart';

class MonthlyReportScreen extends ConsumerWidget {
  const MonthlyReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(storageProvider);
    final userPlan = ref.watch(userPlanProvider);
    final hasPro = userPlan != UserPlan.free;
    final lang = ref.watch(languageProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color ??
        (isDark ? Colors.white : Colors.black);
    final subTextColor = Theme.of(context).textTheme.bodyMedium?.color ??
        (isDark ? Colors.white70 : Colors.black87);
    final accent = ref.watch(accentThemeProvider).color;
    final profile = ref.watch(healthProfileProvider);

    // Get current month's scans
    final now = DateTime.now();
    final monthScans = history
        .where((s) =>
            s.timestamp.month == now.month && s.timestamp.year == now.year)
        .toList();

    // Calculate stats
    final totalScans = monthScans.length;
    final avgScore = totalScans > 0
        ? (monthScans.fold(
                    0,
                    (sum, s) =>
                        sum +
                        (s.score100 > 0
                            ? s.score100
                            : (s.healthScore * 10).round())) /
                totalScans)
            .round()
        : 0;
    final bestScan = totalScans > 0
        ? monthScans.reduce((a, b) =>
            (a.score100 > 0 ? a.score100 : (a.healthScore * 10).round()) >
                    (b.score100 > 0
                        ? b.score100
                        : (b.healthScore * 10).round())
                ? a
                : b)
        : null;
    final worstScan = totalScans > 0
        ? monthScans.reduce((a, b) =>
            (a.score100 > 0 ? a.score100 : (a.healthScore * 10).round()) <
                    (b.score100 > 0
                        ? b.score100
                        : (b.healthScore * 10).round())
                ? a
                : b)
        : null;
    final highScoreCount = monthScans
        .where((s) =>
            (s.score100 > 0 ? s.score100 : (s.healthScore * 10).round()) >= 70)
        .length;
    final lowScoreCount = monthScans
        .where((s) =>
            (s.score100 > 0 ? s.score100 : (s.healthScore * 10).round()) < 40)
        .length;
    final avgNova = totalScans > 0
        ? monthScans.fold(0, (sum, s) => sum + s.novaScore) / totalScans
        : 0.0;

    // Previous month comparison
    final prevMonth = now.month == 1 ? 12 : now.month - 1;
    final prevYear = now.month == 1 ? now.year - 1 : now.year;
    final prevMonthScans = history
        .where(
            (s) => s.timestamp.month == prevMonth && s.timestamp.year == prevYear)
        .toList();
    final prevAvgScore = prevMonthScans.isNotEmpty
        ? (prevMonthScans.fold(
                    0,
                    (sum, s) =>
                        sum +
                        (s.score100 > 0
                            ? s.score100
                            : (s.healthScore * 10).round())) /
                prevMonthScans.length)
            .round()
        : null;

    String monthName;
    try {
      monthName = DateFormat('MMMM yyyy', lang).format(now);
    } catch (_) {
      monthName = DateFormat('MMMM yyyy').format(now);
    }

    return Directionality(
      textDirection:
          TranslationService.isRtl(lang) ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppTheme.getBackgroundColor(context),
        appBar: AppBar(
          title: Text(
            TranslationService.tr(lang, 'monthly_report_title'),
            style: GoogleFonts.outfit(
              color: textColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          backgroundColor: AppTheme.getBackgroundColor(context),
          iconTheme: IconThemeData(color: textColor),
        ),
        body: !hasPro
            ? _buildLockedView(context, lang, textColor, subTextColor, isDark)
            : totalScans == 0
                ? _buildEmptyState(lang, accent, textColor, subTextColor)
                : ListView(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 16),
                    children: [
                      // Month header
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              accent.withValues(alpha: 0.2),
                              accent.withValues(alpha: 0.05),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(24),
                          border:
                              Border.all(color: accent.withValues(alpha: 0.3)),
                        ),
                        child: Column(
                          children: [
                            Text(
                              monthName,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.outfit(
                                color: textColor,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              TranslationService.tr(
                                  lang, 'monthly_report_subtitle'),
                              textAlign: TextAlign.center,
                              style: GoogleFonts.outfit(
                                  color: subTextColor, fontSize: 14),
                            ),
                            const SizedBox(height: 20),
                            CircularPercentIndicator(
                              radius: 55,
                              lineWidth: 8,
                              percent: (avgScore / 100.0).clamp(0.0, 1.0),
                              center: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '$avgScore',
                                    style: GoogleFonts.outfit(
                                      color: textColor,
                                      fontSize: 28,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    TranslationService.tr(
                                        lang, 'monthly_report_avg'),
                                    style: GoogleFonts.outfit(
                                      color: subTextColor,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              progressColor:
                                  AppTheme.scoreColor(avgScore / 10.0, accent),
                              backgroundColor: isDark
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : Colors.black.withValues(alpha: 0.06),
                              circularStrokeCap: CircularStrokeCap.round,
                            ),
                            if (prevAvgScore != null) ...[
                              const SizedBox(height: 12),
                              _buildTrendChip(lang, avgScore, prevAvgScore),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Stats grid
                      Row(
                        children: [
                          Expanded(
                            child: _buildStatTile(
                              PhosphorIcons.chartBar(PhosphorIconsStyle.bold),
                              '$totalScans',
                              TranslationService.tr(
                                  lang, 'monthly_report_total_scans'),
                              accent,
                              textColor,
                              subTextColor,
                              isDark,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildStatTile(
                              PhosphorIcons.fire(PhosphorIconsStyle.bold),
                              '${GamificationService.weeklyStreak}',
                              TranslationService.tr(
                                  lang, 'monthly_report_week_streak'),
                              accent,
                              textColor,
                              subTextColor,
                              isDark,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildStatTile(
                              PhosphorIcons.checkCircle(
                                  PhosphorIconsStyle.bold),
                              '$highScoreCount',
                              TranslationService.tr(
                                  lang, 'monthly_report_clean_finds'),
                              AppTheme.primaryGreen,
                              textColor,
                              subTextColor,
                              isDark,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildStatTile(
                              PhosphorIcons.warning(PhosphorIconsStyle.bold),
                              '$lowScoreCount',
                              TranslationService.tr(
                                  lang, 'monthly_report_toxin_flags'),
                              AppTheme.coralAction,
                              textColor,
                              subTextColor,
                              isDark,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // NOVA average
                      _buildInfoCard(
                        TranslationService.tr(
                            lang, 'monthly_report_avg_processing'),
                        'NOVA ${avgNova.toStringAsFixed(1)}',
                        _novaDescription(avgNova, lang),
                        AppTheme.novaColor(avgNova.round()),
                        textColor,
                        subTextColor,
                        isDark,
                      ),

                      const SizedBox(height: 16),

                      // Best scan
                      if (bestScan != null)
                        _buildProductHighlight(
                          PhosphorIcons.trophy(PhosphorIconsStyle.bold),
                          TranslationService.tr(
                              lang, 'monthly_report_best_product'),
                          bestScan,
                          accent,
                          textColor,
                          subTextColor,
                          isDark,
                        ),

                      const SizedBox(height: 12),

                      // Worst scan
                      if (worstScan != null)
                        _buildProductHighlight(
                          PhosphorIcons.warningOctagon(
                              PhosphorIconsStyle.bold),
                          TranslationService.tr(
                              lang, 'monthly_report_worst_product'),
                          worstScan,
                          AppTheme.coralAction,
                          textColor,
                          subTextColor,
                          isDark,
                        ),

                      const SizedBox(height: 24),

                      // Profile tip
                      _buildProfileTip(
                          lang, profile, accent, textColor, isDark),

                      const SizedBox(height: 80),
                    ],
                  ),
      ),
    );
  }

  Widget _buildLockedView(
    BuildContext context,
    String lang,
    Color textColor,
    Color subTextColor,
    bool isDark,
  ) {
    final surface = isDark ? const Color(0xFF1B1B1F) : Colors.white;
    final divider = AppTheme.getDividerColor(context);
    final activeGreen =
        isDark ? AppTheme.mintFresh : AppTheme.scoreExcellentTextLight;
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
              // Editorial sample Monthly Grade preview card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.scoreExcellent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: AppTheme.scoreExcellent.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              'B+ · 81/100',
                              style: GoogleFonts.outfit(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: activeGreen,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            TranslationService.tr(
                                    lang, 'monthly_report_pts_vs_last')
                                .replaceAll('{n}', '+9'),
                            style: GoogleFonts.outfit(
                              fontSize: 12.5,
                              color: subTextColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(
                      PhosphorIcons.trendUp(PhosphorIconsStyle.bold),
                      size: 32,
                      color: activeGreen,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Text(
                TranslationService.tr(lang, 'monthly_pro_preview_title'),
                textAlign: TextAlign.center,
                style: AppTheme.editorialDisplayStyle(
                  context,
                  fontSize: 23,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                TranslationService.tr(lang, 'monthly_pro_preview_sub'),
                style: GoogleFonts.outfit(
                  color: subTextColor,
                  fontSize: 14.5,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  key: const Key('monthly_report_unlock_pro_btn'),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PaywallScreen()),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.scoreExcellentTextLight,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    TranslationService.tr(lang, 'btn_get_pro'),
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(
      String lang, Color accent, Color textColor, Color subTextColor) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              PhosphorIcons.chartBar(PhosphorIconsStyle.bold),
              color: subTextColor.withValues(alpha: 0.35),
              size: 64,
            ),
            const SizedBox(height: 16),
            Text(
              TranslationService.tr(lang, 'monthly_report_no_scans_title'),
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: textColor,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              TranslationService.tr(lang, 'monthly_report_no_scans_desc'),
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: subTextColor,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrendChip(String lang, num current, num previous) {
    final diff = current - previous;
    final isUp = diff >= 0;
    final signed = '${isUp ? '+' : '-'}${diff.abs().round()}';
    final color = isUp ? AppTheme.scoreExcellentTextLight : AppTheme.scoreBadTextLight;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: (isUp ? AppTheme.primaryGreen : AppTheme.coralAction).withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isUp
                ? PhosphorIcons.arrowUp(PhosphorIconsStyle.bold)
                : PhosphorIcons.arrowDown(PhosphorIconsStyle.bold),
            size: 14,
            color: color,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              TranslationService.tr(lang, 'monthly_report_pts_vs_last')
                  .replaceAll('{n}', signed),
              style: GoogleFonts.outfit(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatTile(IconData icon, String value, String label,
      Color color, Color textColor, Color subTextColor, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardDark : AppTheme.lightSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : const Color(0xFFE5E5EA),
        ),
      ),
      child: Column(
        children: [
          Icon(icon, size: 26, color: color),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.outfit(
              color: textColor,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.outfit(
              color: subTextColor,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(String title, String value, String description,
      Color color, Color textColor, Color subTextColor, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardDark : AppTheme.lightSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : const Color(0xFFE5E5EA),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              value,
              style: GoogleFonts.outfit(
                color: color,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.outfit(
                    color: textColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: GoogleFonts.outfit(
                    color: subTextColor,
                    fontSize: 13,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductHighlight(IconData icon, String label, ScanItem item,
      Color color, Color textColor, Color subTextColor, bool isDark) {
    final s100 = item.score100 > 0
        ? item.score100
        : (item.healthScore * 10).round().clamp(0, 100);
    final scoreColor = AppTheme.scoreColor(s100 / 10.0, color);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardDark : AppTheme.lightSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : const Color(0xFFE5E5EA),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: scoreColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                '$s100',
                style: GoogleFonts.outfit(
                  color: scoreColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 13, color: color),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label,
                        style: GoogleFonts.outfit(
                          color: subTextColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  item.productName,
                  style: GoogleFonts.outfit(
                    color: textColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileTip(String lang, HealthProfile profile, Color accent,
      Color textColor, bool isDark) {
    final tip = _tipForProfile(profile, lang);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            PhosphorIcons.lightbulb(PhosphorIconsStyle.fill),
            size: 24,
            color: accent,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  TranslationService.tr(lang, 'monthly_report_tip_for')
                      .replaceAll('{goal}', profile.label),
                  style: GoogleFonts.outfit(
                    color: textColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  tip,
                  style: GoogleFonts.outfit(
                    color: textColor.withValues(alpha: 0.8),
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _novaDescription(double avgNova, String lang) {
    if (avgNova <= 1.5) return TranslationService.tr(lang, 'monthly_nova_1');
    if (avgNova <= 2.5) return TranslationService.tr(lang, 'monthly_nova_2');
    if (avgNova <= 3.5) return TranslationService.tr(lang, 'monthly_nova_3');
    return TranslationService.tr(lang, 'monthly_nova_4');
  }

  String _tipForProfile(HealthProfile profile, String lang) {
    switch (profile) {
      case HealthProfile.diabetes:
        return TranslationService.tr(lang, 'monthly_tip_diabetes');
      case HealthProfile.weight:
        return TranslationService.tr(lang, 'monthly_tip_weight');
      case HealthProfile.physicality:
        return TranslationService.tr(lang, 'monthly_tip_physicality');
      case HealthProfile.wellness:
        return TranslationService.tr(lang, 'monthly_tip_wellness');
    }
  }
}
