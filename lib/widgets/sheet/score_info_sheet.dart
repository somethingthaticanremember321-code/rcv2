import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../models/product_verdict.dart';
import '../../services/translation_service.dart';
import '../../theme/app_theme.dart';
import '../ui/app_sheet.dart';

/// Modal sheet explaining how the 0-100 score is computed:
/// - Three-part breakdown (Nutrition 60, Additives 30, Processing 10) for foods
/// - Worst-ingredient rule explanation for cosmetics
/// - Score cap indicator if triggered
/// - AI estimate disclosure if present
/// - Single citation/sources line & disclaimer
class ScoreInfoSheet extends StatelessWidget {
  final ProductVerdict verdict;
  final String lang;
  final bool showFullMethodology;

  const ScoreInfoSheet({
    super.key,
    required this.verdict,
    required this.lang,
    this.showFullMethodology = false,
  });

  static Future<void> show({
    required BuildContext context,
    required ProductVerdict verdict,
    required String lang,
    bool showFullMethodology = false,
  }) {
    return AppSheet.show<void>(
      context: context,
      title: TranslationService.tr(lang, 'sheet_score_info_title'),
      child: ScoreInfoSheet(
        verdict: verdict,
        lang: lang,
        showFullMethodology: showFullMethodology,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textPrimary = AppTheme.getTextPrimary(context);
    final textSecondary = AppTheme.getTextSecondary(context);
    final dividerColor = AppTheme.getDividerColor(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1B1B1F) : Colors.white;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Breakdown container
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: dividerColor, width: 1),
            ),
            child: showFullMethodology
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildFoodBreakdown(context),
                      Divider(height: 24, thickness: 1, color: dividerColor),
                      _buildCosmeticExplanation(context),
                    ],
                  )
                : (verdict.isCosmetic
                    ? _buildCosmeticExplanation(context)
                    : _buildFoodBreakdown(context)),
          ),
          const SizedBox(height: 12),

          // Cap notification if applied
          if (verdict.cappedBy != null) ...[
            Container(
              padding: const EdgeInsets.all(14),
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
                    PhosphorIcons.warningCircle(PhosphorIconsStyle.bold),
                    color: AppTheme.scoreBad,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      TranslationService.tr(lang, 'sheet_score_cap_notice'),
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Estimate disclosure if present
          if (verdict.hasEstimates) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.scorePoor.withValues(alpha: isDark ? 0.15 : 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.scorePoor.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    PhosphorIcons.info(PhosphorIconsStyle.bold),
                    color: AppTheme.scorePoor,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      TranslationService.tr(lang, 'sheet_score_estimated'),
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: textPrimary,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Citation Sources & ODbL 1.0 Attribution
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Text(
              '${TranslationService.tr(lang, 'sheet_score_sources')} '
              'Product data sourced in part from Open Food Facts and Open Beauty Facts (ODbL 1.0 · world.openfoodfacts.org/terms-of-use).',
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: textSecondary,
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(height: 6),

          // Prominent Informational / Allergen Disclaimer
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.scorePoor.withValues(alpha: isDark ? 0.14 : 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.scorePoor.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Text(
              '${TranslationService.tr(lang, 'sheet_score_disclaimer')} '
              'Informational only — always check the physical product label for allergens and dietary restrictions.',
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: textPrimary,
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildFoodBreakdown(BuildContext context) {
    final dividerColor = AppTheme.getDividerColor(context);

    return Column(
      children: [
        _buildFormulaRow(
          context: context,
          icon: PhosphorIcons.chartBar(PhosphorIconsStyle.bold),
          title: TranslationService.tr(lang, 'sheet_score_nutrition'),
          maxPoints: '60 pts',
        ),
        Divider(height: 20, thickness: 1, color: dividerColor),
        _buildFormulaRow(
          context: context,
          icon: PhosphorIcons.flask(PhosphorIconsStyle.bold),
          title: TranslationService.tr(lang, 'sheet_score_additives'),
          maxPoints: '30 pts',
        ),
        Divider(height: 20, thickness: 1, color: dividerColor),
        _buildFormulaRow(
          context: context,
          icon: PhosphorIcons.factory(PhosphorIconsStyle.bold),
          title: TranslationService.tr(lang, 'sheet_score_processing'),
          maxPoints: '10 pts',
        ),
      ],
    );
  }

  Widget _buildFormulaRow({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String maxPoints,
  }) {
    final textPrimary = AppTheme.getTextPrimary(context);
    final textSecondary = AppTheme.getTextSecondary(context);

    return Row(
      children: [
        Icon(icon, size: 20, color: textSecondary),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.outfit(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: textPrimary,
            ),
          ),
        ),
        Text(
          maxPoints,
          style: GoogleFonts.outfit(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildCosmeticExplanation(BuildContext context) {
    final textPrimary = AppTheme.getTextPrimary(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          PhosphorIcons.shieldCheck(PhosphorIconsStyle.bold),
          size: 24,
          color: AppTheme.scoreGood,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            TranslationService.tr(lang, 'sheet_score_info_cosmetics'),
            style: GoogleFonts.outfit(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: textPrimary,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
