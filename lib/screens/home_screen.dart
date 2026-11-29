import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../data/demo_products.dart';
import '../data/tips.dart';
import '../models/scan_item.dart';
import '../providers/theme_provider.dart';
import '../providers/user_provider.dart';
import '../services/feedback_service.dart';
import '../services/gamification_service.dart';
import '../services/legacy_verdict_adapter.dart';
import '../services/offline_db_service.dart';
import '../services/scan_controller.dart';
import '../services/storage_service.dart';
import '../services/translation_service.dart';
import '../services/usage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/scan/search_sheet.dart';
import '../widgets/ui/app_sheet.dart';
import '../widgets/ui/feedback_sheet.dart';
import '../widgets/ui/product_tile.dart';
import '../widgets/ui/score_badge.dart';
import '../widgets/ui/score_dot.dart';
import '../widgets/ui/section_header.dart';
import 'history_screen.dart';
import 'paywall_screen.dart';
import 'product_sheet.dart';
import 'scanner_screen.dart';

/// Clean Yuka-inspired Home Dashboard (Phase 8): Strictly under 400 lines.
class HomeScreen extends ConsumerStatefulWidget {
  final void Function(int tabIndex)? onSelectTab;
  final VoidCallback? onOpenScanner;
  final VoidCallback? onOpenSearch;

  const HomeScreen({
    super.key,
    this.onSelectTab,
    this.onOpenScanner,
    this.onOpenSearch,
  });

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _tipDismissed = false;
  bool _feedbackDismissed = false;

  @override
  void initState() {
    super.initState();
    _tipDismissed = TipsData.isDismissedToday();
  }

  String _getGreetingKey() {
    final hour = DateTime.now().hour;
    return hour < 12 ? 'greeting_morning' : (hour < 17 ? 'greeting_afternoon' : 'greeting_evening');
  }

  void _openScanner() {
    if (widget.onOpenScanner != null) return widget.onOpenScanner!();
    Navigator.push(context, MaterialPageRoute(builder: (_) => const ScannerScreen()));
  }

  void _openSearch() {
    if (widget.onOpenSearch != null) return widget.onOpenSearch!();
    SearchSheet.show(
      context: context,
      onSelectBarcode: (barcode) {
        ref.read(scanControllerProvider.notifier).scanBarcode(barcode);
        if (widget.onOpenScanner != null) {
          widget.onOpenScanner!();
        } else {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const ScannerScreen()));
        }
      },
      onSubmitName: (name, ingredients) {
        ref.read(scanControllerProvider.notifier).manualLookup(name, ingredients: ingredients);
        if (widget.onOpenScanner != null) {
          widget.onOpenScanner!();
        } else {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const ScannerScreen()));
        }
      },
    );
  }

  void _openHistory() {
    if (widget.onSelectTab != null) return widget.onSelectTab!(1);
    Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen()));
  }

  void _openProductSheet(ScanItem item) {
    final s100 = item.score100 > 0 ? item.score100 : (item.healthScore * 10).round().clamp(0, 100);
    ProductSheet.show(
      context: context,
      facts: LegacyVerdictAdapter.factsFromV1(name: item.productName, brand: item.brand, barcode: item.barcode, imageUrl: item.imageUrl, json: item.aiResult),
      verdict: LegacyVerdictAdapter.fromV1(item.aiResult, legacyScore100: s100),
      isFavorite: item.isFavorite,
      onToggleFavorite: (fav) {
        final idx = ref.read(storageProvider).indexOf(item);
        if (idx != -1) ref.read(storageProvider.notifier).toggleFavorite(idx);
      },
    );
  }

  void _showNotificationsSheet(String lang) {
    AppSheet.show<void>(
      context: context,
      title: TranslationService.tr(lang, 'notifications_title'),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppTheme.getSurfaceColor(context), borderRadius: BorderRadius.circular(14), border: Border.all(color: AppTheme.getDividerColor(context))),
        child: Row(
          children: [
            Icon(PhosphorIcons.bellSimple(PhosphorIconsStyle.fill), color: AppTheme.scoreGood, size: 24),
            const SizedBox(width: 12),
            Expanded(child: Text(TranslationService.tr(lang, 'notifications_empty'), style: GoogleFonts.outfit(fontSize: 14, color: AppTheme.getTextSecondary(context)))),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final hasPro = ref.watch(userPlanProvider) != UserPlan.free;
    final accent = ref.watch(accentThemeProvider).color;
    final history = ref.watch(storageProvider);
    final dbProgress = ref.watch(dbProgressProvider);
    final textPrimary = AppTheme.getTextPrimary(context);
    final textSecondary = AppTheme.getTextSecondary(context);
    final surfaceColor = AppTheme.getSurfaceColor(context);
    final dividerColor = AppTheme.getDividerColor(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
    final pantryScans = history.where((s) => s.timestamp.isAfter(thirtyDaysAgo)).toList();
    final showCasualFeedback = !_feedbackDismissed &&
        FeedbackService.shouldShowCasualPrompt(totalScans: history.length);

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      body: SafeArea(
        child: RefreshIndicator(
          color: accent,
          onRefresh: () async => setState(() => _tipDismissed = TipsData.isDismissedToday()),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Section 1: Greeting + Bell + Search Bar ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        TranslationService.tr(lang, _getGreetingKey()),
                        style: AppTheme.editorialDisplayStyle(
                          context,
                          fontSize: 25,
                          color: textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(PhosphorIcons.bell(PhosphorIconsStyle.bold), size: 22, color: textPrimary),
                      onPressed: () => _showNotificationsSheet(lang),
                      tooltip: TranslationService.tr(lang, 'notifications_title'),
                    ),
                  ],
                ),
                if (!dbProgress.isReady && dbProgress.progress > 0 && dbProgress.progress < 1.0) ...[
                  const SizedBox(height: 8),
                  Text(
                    TranslationService.tr(lang, 'home_db_preparing').replaceAll('{n}', '${(dbProgress.progress * 100).toInt()}'),
                    style: GoogleFonts.outfit(fontSize: 12, color: textSecondary, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(value: dbProgress.progress, minHeight: 3, backgroundColor: dividerColor, valueColor: AlwaysStoppedAnimation<Color>(accent)),
                  ),
                ],
                const SizedBox(height: 14),
                GestureDetector(
                  key: const Key('home_search_bar'),
                  onTap: _openSearch,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(color: surfaceColor, borderRadius: BorderRadius.circular(12), border: Border.all(color: dividerColor)),
                    child: Row(
                      children: [
                        Icon(PhosphorIcons.magnifyingGlass(PhosphorIconsStyle.bold), size: 18, color: textSecondary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            TranslationService.tr(lang, 'home_search_hint'),
                            style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w500, color: textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // ── Section 2: Two Actions (Scan & Type a name) ──
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        key: const Key('home_action_scan'),
                        onPressed: _openScanner,
                        icon: Icon(PhosphorIcons.barcode(PhosphorIconsStyle.bold), size: 20),
                        label: Text(TranslationService.tr(lang, 'home_action_scan'), style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 15)),
                        style: ElevatedButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white, elevation: 0, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('home_action_type'),
                        onPressed: _openSearch,
                        icon: Icon(PhosphorIcons.keyboard(PhosphorIconsStyle.bold), size: 20, color: textPrimary),
                        label: Text(TranslationService.tr(lang, 'home_action_type'), style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 15, color: textPrimary)),
                        style: OutlinedButton.styleFrom(backgroundColor: surfaceColor, side: BorderSide(color: dividerColor), elevation: 0, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                if (!hasPro) ...[
                  _buildProQuotaStrip(lang, surfaceColor, dividerColor, textPrimary, textSecondary, isDark),
                  const SizedBox(height: 16),
                ],

                // ── Section 3: "Your pantry" Card ──
                _buildPantryCard(lang, pantryScans, dividerColor, surfaceColor, textPrimary, textSecondary),
                const SizedBox(height: 20),

                // ── Section 4: Recent Scans (Last 5) ──
                SectionHeader(
                  title: TranslationService.tr(lang, 'home_recent_title'),
                  actionLabel: history.isNotEmpty ? TranslationService.tr(lang, 'home_see_all') : null,
                  onAction: history.isNotEmpty ? _openHistory : null,
                ),
                const SizedBox(height: 8),
                if (history.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: dividerColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              PhosphorIcons.sparkle(PhosphorIconsStyle.fill),
                              size: 16,
                              color: AppTheme.mintFresh,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                TranslationService.tr(lang, 'home_demo_header'),
                                style: GoogleFonts.outfit(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ...DemoProductsData.all.map((demo) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: InkWell(
                              onTap: () => ProductSheet.show(
                                context: context,
                                facts: demo.facts,
                                verdict: demo.verdict,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.03),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: dividerColor),
                                ),
                                child: Row(
                                  children: [
                                    ScoreBadge(score: demo.verdict.score, lang: lang),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            demo.facts.name,
                                            style: GoogleFonts.outfit(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: textPrimary,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text(
                                            demo.facts.brand,
                                            style: GoogleFonts.outfit(
                                              fontSize: 12,
                                              color: textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      PhosphorIcons.arrowRight(PhosphorIconsStyle.bold),
                                      size: 16,
                                      color: textSecondary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  )
                else
                  Container(
                    decoration: BoxDecoration(color: surfaceColor, borderRadius: BorderRadius.circular(14), border: Border.all(color: dividerColor)),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: history.take(5).length,
                      separatorBuilder: (_, __) => Divider(height: 1, indent: 72, endIndent: 12, color: dividerColor),
                      itemBuilder: (ctx, idx) {
                        final item = history[idx];
                        final score = item.score100 > 0 ? item.score100 : (item.healthScore * 10).round().clamp(0, 100);
                        return ProductTile(
                          productName: item.productName,
                          brand: item.brand,
                          imageUrl: item.imageUrl,
                          score: score,
                          isCosmetic: item.isCosmetic,
                          onTap: () => _openProductSheet(item),
                        );
                      },
                    ),
                  ),

                // ── Section 5: Tip of the day ──
                if (!_tipDismissed) ...[
                  const SizedBox(height: 20),
                  _buildTipCard(lang, surfaceColor, dividerColor, textPrimary, textSecondary),
                ],

                // ── Casual Multilingual Feedback Prompt (>= 4 scans, non-gating) ──
                if (showCasualFeedback) ...[
                  const SizedBox(height: 16),
                  _buildCasualFeedbackCard(lang, surfaceColor, dividerColor, textPrimary, textSecondary),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProQuotaStrip(
    String lang,
    Color surfaceColor,
    Color dividerColor,
    Color textPrimary,
    Color textSecondary,
    bool isDark,
  ) {
    final remainingFree = UsageService.getRemainingScans(false);
    final allTime = UsageService.getAllTimeScansCompleted();
    final adsRemaining = UsageService.getRemainingAds();
    final adsEnabled = UsageService.adsSupportedOnPlatform;
    final isHardLimit = remainingFree == 0 &&
        (!adsEnabled || allTime >= UsageService.maxAllTimeScans);
    final inAdTier = adsEnabled && !isHardLimit && allTime >= UsageService.freeInitialScans;

    final String statusText;
    final Color statusColor;
    if (isHardLimit) {
      statusText = TranslationService.tr(lang, 'home_quota_limit');
      statusColor = AppTheme.scoreBad;
    } else if (inAdTier) {
      statusText = '$adsRemaining/${UsageService.maxRewardedAds} ${TranslationService.tr(lang, 'home_quota_ad_tier')}';
      statusColor = AppTheme.scorePoor;
    } else {
      statusText = '$remainingFree/${UsageService.freeInitialScans} ${TranslationService.tr(lang, 'home_quota_free_left')}';
      statusColor = isDark ? AppTheme.mintFresh : AppTheme.scoreExcellentTextLight;
    }

    return Material(
      key: const Key('home_pro_quota_strip'),
      color: surfaceColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PaywallScreen())),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: dividerColor),
          ),
          child: Row(
            children: [
              Icon(PhosphorIcons.crown(PhosphorIconsStyle.fill), size: 18, color: statusColor),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  statusText,
                  style: GoogleFonts.outfit(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppTheme.scoreExcellentTextLight,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  TranslationService.tr(lang, 'home_quota_unlock_cta'),
                  style: GoogleFonts.outfit(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCasualFeedbackCard(
    String lang,
    Color surfaceColor,
    Color dividerColor,
    Color textPrimary,
    Color textSecondary,
  ) {
    return Container(
      key: const Key('home_casual_feedback_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(PhosphorIcons.chatCircleDots(PhosphorIconsStyle.bold), size: 18, color: AppTheme.scoreExcellentTextLight),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  TranslationService.tr(lang, 'feedback_banner_title'),
                  style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w700, color: textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            TranslationService.tr(lang, 'feedback_banner_sub'),
            style: GoogleFonts.outfit(fontSize: 12.5, color: textSecondary, height: 1.35),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  backgroundColor: AppTheme.scoreExcellentTextLight,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => showFeedbackSheet(context),
                child: Text(
                  TranslationService.tr(lang, 'feedback_banner_cta'),
                  style: GoogleFonts.outfit(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48), foregroundColor: textSecondary),
                onPressed: () async {
                  setState(() => _feedbackDismissed = true);
                  await FeedbackService.dismissCasualPrompt();
                },
                child: Text(
                  TranslationService.tr(lang, 'feedback_not_now'),
                  style: GoogleFonts.outfit(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPantryCard(String lang, List<ScanItem> scans, Color divider, Color surface, Color textP, Color textS) {
    if (scans.isEmpty) {
      return GestureDetector(
        key: const Key('home_pantry_empty_card'),
        onTap: _openScanner,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: divider)),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: AppTheme.scoreGood.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                child: Icon(PhosphorIcons.archive(PhosphorIconsStyle.bold), color: AppTheme.scoreGood, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(TranslationService.tr(lang, 'home_pantry_title'), style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700, color: textP)),
                    const SizedBox(height: 2),
                    Text(TranslationService.tr(lang, 'home_pantry_empty_title'), style: GoogleFonts.outfit(fontSize: 13, color: textS)),
                  ],
                ),
              ),
              Icon(PhosphorIcons.caretRight(PhosphorIconsStyle.bold), size: 16, color: textS),
            ],
          ),
        ),
      );
    }

    int total = 0, good = 0, poor = 0, bad = 0;
    for (final it in scans) {
      final s = it.score100 > 0 ? it.score100 : (it.healthScore * 10).round().clamp(0, 100);
      total += s;
      if (s >= 50) {
        good++;
      } else if (s >= 25) {
        poor++;
      } else {
        bad++;
      }
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final avg = (total / scans.length).round().clamp(0, 100);
    final streak = GamificationService.dailyStreak;
    final grade = GamificationService.gradeForAverage(avg.toDouble());
    final redFlags = GamificationService.countRedFlagsAvoided(scans);
    final gradeColor = AppTheme.colorForScore(avg);
    final redFlagsAccent = redFlags > 0 ? AppTheme.scoreBad : AppTheme.scoreExcellent;
    final redFlagsText = redFlags == 0
        ? TranslationService.tr(lang, 'home_red_flags_zero')
        : TranslationService.tr(lang, 'home_red_flags_caught').replaceAll('{n}', '$redFlags');

    return GestureDetector(
      key: const Key('home_pantry_active_card'),
      onTap: _openHistory,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: divider)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    TranslationService.tr(lang, 'home_pantry_title'),
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700, color: textP),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  TranslationService.tr(lang, 'home_pantry_products_count').replaceAll('{n}', '${scans.length}'),
                  style: GoogleFonts.outfit(fontSize: 13, color: textS, fontWeight: FontWeight.w500),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ScoreBadge(score: avg, lang: lang),
                      Container(
                        key: const Key('home_pantry_grade_badge'),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: gradeColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          TranslationService.tr(lang, 'home_pantry_grade').replaceAll('{g}', grade),
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.contrastTextOn(gradeColor),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (streak > 0) ...[
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 140),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          PhosphorIcons.fire(PhosphorIconsStyle.fill),
                          size: 15,
                          color: isDark ? AppTheme.scorePoor : AppTheme.scorePoorTextLight,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            TranslationService.tr(lang, 'home_streak_line')
                                .replaceAll('{n}', '$streak')
                                .replaceAll('🔥', '')
                                .trim(),
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isDark ? AppTheme.scorePoor : AppTheme.scorePoorTextLight,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Flexible(
                  child: Container(
                    key: const Key('home_red_flags_caught'),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: redFlagsAccent.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: redFlagsAccent.withValues(alpha: 0.25)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          PhosphorIcons.shieldWarning(PhosphorIconsStyle.bold),
                          size: 14,
                          color: redFlagsAccent,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            redFlagsText,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: textP,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _dotCount(AppTheme.scoreGood, '$good', textS),
                const SizedBox(width: 12),
                _dotCount(AppTheme.scorePoor, '$poor', textS),
                const SizedBox(width: 12),
                _dotCount(AppTheme.scoreBad, '$bad', textS),
                const Spacer(),
                Icon(PhosphorIcons.caretRight(PhosphorIconsStyle.bold), size: 16, color: textS),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _dotCount(Color dot, String c, Color textS) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [ScoreDot(color: dot, size: 7), const SizedBox(width: 5), Text(c, style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600, color: textS))],
  );

  Widget _buildTipCard(String lang, Color surface, Color divider, Color textP, Color textS) {
    final tip = TipsData.getDailyTip();
    return Container(
      key: const Key('home_tip_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: divider)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(PhosphorIcons.lightbulb(PhosphorIconsStyle.fill), size: 18, color: AppTheme.riskLimited),
              const SizedBox(width: 8),
              Text(TranslationService.tr(lang, 'home_tip_title'), style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w700, color: textP)),
              const Spacer(),
              Semantics(
                button: true,
                label: MaterialLocalizations.of(context).closeButtonTooltip,
                child: InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: () async {
                    await TipsData.dismissToday();
                    setState(() => _tipDismissed = true);
                  },
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Center(
                      child: Icon(PhosphorIcons.x(PhosphorIconsStyle.bold), size: 16, color: textS),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(tip.localizedText(lang), style: GoogleFonts.outfit(fontSize: 13, height: 1.4, color: textS)),
        ],
      ),
    );
  }
}
