import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../models/macro_split.dart';
import '../models/product_facts.dart';
import '../models/product_verdict.dart';
import '../providers/user_provider.dart';
import '../services/feedback_service.dart';
import '../services/share_service.dart';
import '../services/storage_service.dart';
import '../services/translation_service.dart';
import '../services/scan_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/sheet/additive_card.dart';
import '../widgets/sheet/effects_card.dart';
import '../widgets/sheet/energy_split_bar.dart';
import '../widgets/sheet/row_detail_sheet.dart';
import '../widgets/sheet/score_breakdown_card.dart';
import '../widgets/sheet/score_info_sheet.dart';
import '../widgets/sheet/takeaway_chips.dart';
import '../widgets/ui/fact_row.dart';
import '../widgets/ui/fact_section.dart';
import '../widgets/ui/product_card.dart';
import '../widgets/ui/product_header.dart';
import '../widgets/ui/section_header.dart';
import 'alternatives_list_screen.dart';
import 'paywall_screen.dart';
import 'dietitian_screen.dart';

/// Clean Yuka-style product results sheet:
/// - 72px packshot header with score badge and info icon
/// - Negatives and Positives interactive fact row groups
/// - "In short" 2-sentence AI overview with optional 1-line roast
/// - "Better options" horizontal carousel
/// - Quick action row (Ask AI, Share, Favorite, Change Category)
class ProductSheet extends ConsumerStatefulWidget {
  final ProductFacts facts;
  final ProductVerdict verdict;
  final String? avoidListWarning;
  final VoidCallback? onChangeCategory;
  final VoidCallback? onAskAI;
  final VoidCallback? onShare;
  final ValueChanged<bool>? onToggleFavorite;
  final bool initialIsFavorite;
  final bool isModal;

  const ProductSheet({
    super.key,
    required this.facts,
    required this.verdict,
    this.avoidListWarning,
    this.onChangeCategory,
    this.onAskAI,
    this.onShare,
    this.onToggleFavorite,
    this.initialIsFavorite = false,
    this.isModal = false,
  });

  /// Static helper to display this sheet modally over the scanner or dashboard
  static Future<void> show({
    required BuildContext context,
    required ProductFacts facts,
    required ProductVerdict verdict,
    String? avoidListWarning,
    VoidCallback? onChangeCategory,
    VoidCallback? onAskAI,
    VoidCallback? onShare,
    ValueChanged<bool>? onToggleFavorite,
    bool isFavorite = false,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      enableDrag: true,
      builder: (ctx) => FractionallySizedBox(
        heightFactor: 0.92,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: ProductSheet(
            facts: facts,
            verdict: verdict,
            avoidListWarning: avoidListWarning,
            onChangeCategory: onChangeCategory,
            onAskAI: onAskAI,
            onShare: onShare,
            onToggleFavorite: onToggleFavorite,
            initialIsFavorite: isFavorite,
            isModal: true,
          ),
        ),
      ),
    );
  }

  @override
  ConsumerState<ProductSheet> createState() => _ProductSheetState();
}

class _ProductSheetState extends ConsumerState<ProductSheet> {
  late bool _isFavorite;
  bool _showPerServing = false;

  @override
  void initState() {
    super.initState();
    _isFavorite = widget.initialIsFavorite;
    if (widget.isModal) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        int totalScans = 0;
        try {
          totalScans = ref.read(storageProvider).length;
        } catch (_) {}
        FeedbackService.maybePromptNativeReview(
          totalScans: totalScans,
          latestScore: widget.verdict.score,
        );
      });
    }
  }

  void _handleFavoriteToggle() {
    setState(() => _isFavorite = !_isFavorite);
    widget.onToggleFavorite?.call(_isFavorite);
  }

  @override
  Widget build(BuildContext context) {
    String lang = 'en';
    try {
      lang = ref.watch(languageProvider);
    } catch (_) {
      lang = 'en';
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = AppTheme.getBackgroundColor(context);
    final surfaceColor = AppTheme.getSurfaceColor(context);
    final textPrimary = AppTheme.getTextPrimary(context);
    final textSecondary = AppTheme.getTextSecondary(context);
    final dividerColor = AppTheme.getDividerColor(context);

    final scanState = ref.watch(scanControllerProvider);
    final isMatchingBarcode = scanState.barcode == widget.facts.barcode;
    final facts = (isMatchingBarcode && scanState.facts != null)
        ? scanState.facts!
        : widget.facts;
    final verdict = (isMatchingBarcode && scanState.verdict != null)
        ? scanState.verdict!
        : widget.verdict;
    final isEnriching = isMatchingBarcode && scanState.isEnriching;

    final hasServingSize = facts.servingSizeG != null && facts.servingSizeG! > 0;
    final servingMultiplier = (_showPerServing && hasServingSize) ? (facts.servingSizeG! / 100.0) : 1.0;

    final basisText = _showPerServing && hasServingSize
        ? '${TranslationService.tr(lang, 'per_serving_tab')} (${facts.servingSizeG!.round()}g)'
        : (verdict.hasEstimates
            ? TranslationService.tr(lang, 'basis_estimated')
            : (verdict.servingSizeText ?? TranslationService.tr(lang, 'per_100g')));

    final macroSplit = MacroSplit.from(facts.nutrition);

    final content = SafeArea(
      top: !widget.isModal,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag handle if shown inside modal
            if (widget.isModal) ...[
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(top: 4, bottom: 12),
                  decoration: BoxDecoration(
                    color: dividerColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],

            // Top action bar (close / back button)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (!widget.isModal)
                  IconButton(
                    icon: Icon(
                      PhosphorIcons.arrowLeft(PhosphorIconsStyle.bold),
                      color: textPrimary,
                    ),
                    onPressed: () => Navigator.of(context).maybePop(),
                  )
                else
                  const SizedBox.shrink(),
                Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        _isFavorite
                            ? PhosphorIcons.heart(PhosphorIconsStyle.fill)
                            : PhosphorIcons.heart(PhosphorIconsStyle.regular),
                        color: _isFavorite ? AppTheme.scoreBad : textSecondary,
                      ),
                      onPressed: _handleFavoriteToggle,
                    ),
                    if (widget.onShare != null)
                      IconButton(
                        icon: Icon(
                          PhosphorIcons.shareNetwork(PhosphorIconsStyle.regular),
                          color: textSecondary,
                        ),
                        onPressed: widget.onShare,
                      ),
                    if (widget.isModal)
                      IconButton(
                        icon: Icon(
                          PhosphorIcons.x(PhosphorIconsStyle.bold),
                          color: textSecondary,
                        ),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Avoid List / Blacklist Warning Banner (Section 13.9)
            if (widget.avoidListWarning != null && widget.avoidListWarning!.isNotEmpty) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.scoreBad.withValues(alpha: isDark ? 0.15 : 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.scoreBad.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      PhosphorIcons.warning(PhosphorIconsStyle.fill),
                      color: AppTheme.scoreBad,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        TranslationService.tr(lang, 'avoid_list_banner')
                            .replaceAll('{item}', widget.avoidListWarning!),
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // AI Enrichment Banner
            if (isEnriching) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.mintFresh.withValues(alpha: isDark ? 0.15 : 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.mintFresh.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(AppTheme.mintFresh),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        TranslationService.tr(lang, 'loading_analyzing_product'),
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.mintFresh,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // 1. Product Header (Section 13.2)
            ProductHeader(
              productName: facts.name,
              brand: facts.brand,
              imageUrl: facts.imageUrl,
              score: verdict.score,
              verdictWord: AppTheme.verdictFor(verdict.score),
              isCosmetic: verdict.isCosmetic,
              lang: lang,
              onInfoTap: () => ScoreInfoSheet.show(
                context: context,
                verdict: verdict,
                lang: lang,
              ),
            ),
            const SizedBox(height: 14),

            // Key Takeaways Chips (NEW)
            if (verdict.keyTakeaways.isNotEmpty) ...[
              TakeawayChips(
                takeaways: verdict.keyTakeaways,
                score: verdict.score,
              ),
              const SizedBox(height: 16),
            ],

            // Transparent Score Breakdown (NEW)
            if (verdict.breakdown != null) ...[
              ScoreBreakdownCard(
                breakdown: verdict.breakdown,
                lang: lang,
              ),
              const SizedBox(height: 16),
            ],

            // Caloric Energy Split Bar (NEW)
            if (macroSplit != null) ...[
              EnergySplitBar(
                split: macroSplit,
                nutrition: facts.nutrition,
                lang: lang,
              ),
              const SizedBox(height: 16),
            ],

            // How it may affect your body (NEW)
            if (!verdict.isCosmetic) ...[
              EffectsCard(
                facts: facts,
                lang: lang,
              ),
              const SizedBox(height: 16),
            ],

            // Serving size toggle (NEW)
            if (hasServingSize && !verdict.isCosmetic) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _showPerServing = false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: !_showPerServing ? surfaceColor : Colors.transparent,
                            borderRadius: BorderRadius.circular(9),
                            boxShadow: !_showPerServing
                                ? [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.06), blurRadius: 4)]
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            TranslationService.tr(lang, 'per_100g_tab'),
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              fontWeight: !_showPerServing ? FontWeight.w700 : FontWeight.w500,
                              color: !_showPerServing ? textPrimary : textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _showPerServing = true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: _showPerServing ? surfaceColor : Colors.transparent,
                            borderRadius: BorderRadius.circular(9),
                            boxShadow: _showPerServing
                                ? [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.06), blurRadius: 4)]
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${TranslationService.tr(lang, 'per_serving_tab')} (${facts.servingSizeG!.round()}g)',
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              fontWeight: _showPerServing ? FontWeight.w700 : FontWeight.w500,
                              color: _showPerServing ? textPrimary : textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // 2. Negatives Section (Section 13.3)
            FactSection(
              title: TranslationService.tr(lang, 'section_negatives'),
              basisText: basisText,
              emptyMessage: TranslationService.tr(lang, 'empty_negatives'),
              rows: verdict.negatives.take(6).map((item) {
                final displayValue = (item.value != null && _showPerServing && hasServingSize)
                    ? '${(item.value! * servingMultiplier).toStringAsFixed(1)} ${item.unit ?? ''}'
                    : item.valueText;
                return FactRow(
                  icon: FactRow.iconForId(item.id),
                  title: TranslationService.tr(lang, item.labelKey),
                  subtitle: TranslationService.tr(lang, item.descKey),
                  valueText: displayValue,
                  level: item.level,
                  onTap: () => RowDetailSheet.show(
                    context: context,
                    fact: item,
                    lang: lang,
                    isCosmetic: verdict.isCosmetic,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // 3. Positives Section (Section 13.3)
            if (verdict.positives.isNotEmpty) ...[
              FactSection(
                title: TranslationService.tr(lang, 'section_positives'),
                basisText: basisText,
                rows: verdict.positives.take(6).map((item) {
                  final displayValue = (item.value != null && _showPerServing && hasServingSize)
                      ? '${(item.value! * servingMultiplier).toStringAsFixed(1)} ${item.unit ?? ''}'
                      : item.valueText;
                  return FactRow(
                    icon: FactRow.iconForId(item.id),
                    title: TranslationService.tr(lang, item.labelKey),
                    subtitle: TranslationService.tr(lang, item.descKey),
                    valueText: displayValue,
                    level: item.level,
                    onTap: () => RowDetailSheet.show(
                      context: context,
                      fact: item,
                      lang: lang,
                      isCosmetic: verdict.isCosmetic,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
            ],

            // Curated Additive & Preservative Intelligence (NEW)
            if (facts.additives.isNotEmpty && !verdict.isCosmetic) ...[
              AdditiveCard(
                additives: facts.additives,
                lang: lang,
              ),
              const SizedBox(height: 20),
            ],

            // 4. "In Short" Overview & Roast (Section 13.5)
            if (verdict.overview.isNotEmpty || verdict.roast != null) ...[
              SectionHeader(
                title: TranslationService.tr(lang, 'overview_title'),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1B1B1F) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: dividerColor, width: 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (verdict.overview.isNotEmpty)
                      Text(
                        verdict.overview,
                        style: GoogleFonts.outfit(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: textPrimary,
                          height: 1.4,
                        ),
                      ),
                    if (verdict.roast != null && verdict.roast!.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        '“${verdict.roast}”',
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.w500,
                          color: textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // 5. "Better options" Horizontal Carousel (Section 13.6)
            if (verdict.alternatives.isNotEmpty) ...[
              Builder(builder: (context) {
                final isPro = ref.watch(userPlanProvider) != UserPlan.free;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionHeader(
                      title: TranslationService.tr(lang, 'alternatives_title'),
                      actionLabel: isPro
                          ? TranslationService.tr(lang, 'btn_see_all')
                          : TranslationService.tr(lang, 'sheet_swaps_locked_cta'),
                      onAction: () {
                        if (!isPro) {
                          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PaywallScreen()));
                          return;
                        }
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => AlternativesListScreen(
                              alternatives: verdict.alternatives,
                              isCosmetic: verdict.isCosmetic,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    if (!isPro)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.scoreExcellent.withValues(alpha: 0.35)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: AppTheme.scoreExcellent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    '${verdict.alternatives.first.score}',
                                    style: GoogleFonts.outfit(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: isDark ? AppTheme.mintFresh : AppTheme.scoreExcellentTextLight,
                                    ),
                                  ),
                                  Text(
                                    '/100',
                                    style: GoogleFonts.outfit(fontSize: 10, color: textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    TranslationService.tr(lang, 'sheet_swaps_locked_title'),
                                    style: GoogleFonts.outfit(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    verdict.alternatives.first.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.outfit(fontSize: 12, color: textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(48, 42),
                                backgroundColor: AppTheme.scoreExcellentTextLight,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const PaywallScreen()),
                              ),
                              child: Text(
                                TranslationService.tr(lang, 'home_quota_unlock_cta'),
                                style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      SizedBox(
                        height: 195,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          itemCount: verdict.alternatives.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 12),
                          itemBuilder: (context, index) {
                            final alt = verdict.alternatives[index];
                            return ProductCard(
                              productName: alt.name,
                              brand: alt.brand,
                              imageUrl: alt.imageUrl,
                              score: alt.score,
                              verdictWord: AppTheme.verdictFor(alt.score),
                              isCosmetic: verdict.isCosmetic,
                              onTap: () async {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${TranslationService.tr(lang, 'loading_analyzing_product')} (${alt.name})...',
                                    ),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                                await ref.read(scanControllerProvider.notifier).lookupAlternative(
                                  alt.name,
                                  category: verdict.isCosmetic ? ProductCategory.cosmetic : ProductCategory.food,
                                );
                                if (context.mounted) {
                                  final nextState = ref.read(scanControllerProvider);
                                  if (nextState.facts != null && nextState.verdict != null) {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => ProductSheet(
                                          facts: nextState.facts!,
                                          verdict: nextState.verdict!,
                                        ),
                                      ),
                                    );
                                  }
                                }
                              },
                            );
                          },
                        ),
                      ),
                  ],
                );
              }),
              const SizedBox(height: 20),
            ],

            // 6. Action Row (Section 13.7)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: dividerColor, width: 1),
              ),
              child: Row(
                children: [
                  // Ask AI Button (wired to Dietitian with initial prompt)
                  Expanded(
                    child: InkWell(
                      onTap: widget.onAskAI ??
                          () {
                            final isPro = ref.read(userPlanProvider) != UserPlan.free;
                            if (!isPro) {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const PaywallScreen(),
                                ),
                              );
                              return;
                            }
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => DietitianScreen(
                                  initialPrompt:
                                      'What do you think about ${facts.name} (Health Score: ${verdict.score}/100)? Is it safe for my health goals?',
                                ),
                              ),
                            );
                          },
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              PhosphorIcons.chatTeardropDots(PhosphorIconsStyle.bold),
                              size: 18,
                              color: textPrimary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              TranslationService.tr(lang, 'btn_ask_ai'),
                              style: GoogleFonts.outfit(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Container(width: 1, height: 24, color: dividerColor),
                  // Share Button (wired to ShareService)
                  Expanded(
                    child: InkWell(
                      onTap: widget.onShare ??
                          () {
                            ShareService.shareProductText(
                              productName: facts.name,
                              score: verdict.score,
                              brand: facts.brand,
                              lang: lang,
                            );
                          },
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              PhosphorIcons.shareNetwork(PhosphorIconsStyle.bold),
                              size: 18,
                              color: textPrimary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              TranslationService.tr(lang, 'btn_share'),
                              style: GoogleFonts.outfit(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Wrong type? Change category button (Section 12.5)
            if (widget.onChangeCategory != null)
              Center(
                child: TextButton(
                  onPressed: widget.onChangeCategory,
                  child: Text(
                    TranslationService.tr(lang, 'btn_change_type'),
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    if (widget.isModal) {
      return Material(color: bgColor, child: content);
    }

    return Scaffold(
      backgroundColor: bgColor,
      body: content,
    );
  }
}
