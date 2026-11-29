import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/additive_risk.dart';
import '../../data/cosmetic_risk.dart';
import '../../models/product_facts.dart';
import '../../models/product_verdict.dart';
import '../../services/translation_service.dart';
import '../../theme/app_theme.dart';
import '../ui/app_sheet.dart';
import '../ui/score_dot.dart';

/// Modal detail sheet shown when tapping a fact row:
/// - Title with row name and amount
/// - Traffic-light horizontal scale bar with a position marker
/// - One plain-language explanation sentence
/// - Breakdown of specific additives or cosmetic ingredients with their own risk dots
class RowDetailSheet extends StatelessWidget {
  final FactRowData fact;
  final String lang;
  final bool isCosmetic;

  const RowDetailSheet({
    super.key,
    required this.fact,
    required this.lang,
    this.isCosmetic = false,
  });

  static Future<void> show({
    required BuildContext context,
    required FactRowData fact,
    required String lang,
    bool isCosmetic = false,
  }) {
    return AppSheet.show<void>(
      context: context,
      title: TranslationService.tr(lang, fact.labelKey),
      child: RowDetailSheet(
        fact: fact,
        lang: lang,
        isCosmetic: isCosmetic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textPrimary = AppTheme.getTextPrimary(context);
    final dividerColor = AppTheme.getDividerColor(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1B1B1F) : Colors.white;

    final detailSentence = _resolveDetailSentence(lang, fact);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Value & Level Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (fact.valueText.isNotEmpty)
                Text(
                  fact.valueText,
                  style: GoogleFonts.outfit(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
              Row(
                children: [
                  ScoreDot(level: fact.level, size: 12),
                  const SizedBox(width: 8),
                  Text(
                    TranslationService.tr(lang, fact.descKey),
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.colorForLevel(fact.level),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Scale bar (if applicable, e.g. nutrition metrics)
          if (fact.scalePosition != null) ...[
            _buildScaleBar(context, fact.scalePosition!),
            const SizedBox(height: 18),
          ],

          // Plain explanation sentence
          if (detailSentence.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: dividerColor, width: 1),
              ),
              child: Text(
                detailSentence,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: textPrimary,
                  height: 1.35,
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Breakdown list for additives or ingredients
          if (fact.detailItems.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                TranslationService.tr(lang, isCosmetic ? 'row_cosmetics' : 'row_additives'),
                style: GoogleFonts.outfit(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: dividerColor, width: 1),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemCount: fact.detailItems.length,
                  separatorBuilder: (_, __) => Divider(
                    height: 1,
                    thickness: 1,
                    indent: 40,
                    color: dividerColor,
                  ),
                  itemBuilder: (context, i) {
                    final item = fact.detailItems[i];
                    return _buildDetailItemRow(context, item, isCosmetic);
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  Widget _buildScaleBar(BuildContext context, double position) {
    final textSecondary = AppTheme.getTextSecondary(context);
    final clampedPos = position.clamp(0.0, 1.0);

    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final barWidth = constraints.maxWidth;
            final markerX = (barWidth - 14) * clampedPos;

            return Stack(
              clipBehavior: Clip.none,
              children: [
                // 3-segment bar: Green -> Orange -> Red
                Container(
                  height: 10,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(5),
                    gradient: const LinearGradient(
                      colors: [
                        AppTheme.scoreExcellent,
                        AppTheme.scoreGood,
                        AppTheme.scorePoor,
                        AppTheme.scoreBad,
                      ],
                      stops: [0.0, 0.35, 0.65, 1.0],
                    ),
                  ),
                ),
                // Position indicator marker
                Positioned(
                  left: markerX,
                  top: -3,
                  child: Container(
                    width: 14,
                    height: 16,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.black54, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.25),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 6),
        // Low / High boundary labels
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              TranslationService.tr(lang, 'scale_low'),
              style: GoogleFonts.outfit(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: textSecondary,
              ),
            ),
            Text(
              TranslationService.tr(lang, 'scale_high'),
              style: GoogleFonts.outfit(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDetailItemRow(BuildContext context, String item, bool isCosmetic) {
    final textPrimary = AppTheme.getTextPrimary(context);
    final textSecondary = AppTheme.getTextSecondary(context);

    Level itemLevel = Level.good;
    String subtitle = '';

    if (isCosmetic) {
      final fact = CosmeticDatabase.evaluateIngredient(item);
      itemLevel = _mapRiskToLevel(fact.risk);
      subtitle = fact.concerns.map((c) {
        switch (c) {
          case SkinConcern.hormones:
            return TranslationService.tr(lang, 'row_hormones');
          case SkinConcern.irritant:
            return TranslationService.tr(lang, 'row_irritants');
          case SkinConcern.pores:
            return TranslationService.tr(lang, 'row_pores');
          case SkinConcern.fragrance:
            return TranslationService.tr(lang, 'row_fragrance');
          case SkinConcern.helper:
            return TranslationService.tr(lang, 'row_skin_helpers');
        }
      }).join(', ');
    } else {
      final risk = AdditiveDatabase.evaluate(item);
      itemLevel = _mapRiskToLevel(risk);
      subtitle = _riskSubtitle(lang, risk);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          ScoreDot(level: itemLevel, size: 9),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item,
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: textPrimary,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Level _mapRiskToLevel(RiskLevel risk) {
    switch (risk) {
      case RiskLevel.high:
        return Level.bad;
      case RiskLevel.moderate:
        return Level.moderate;
      case RiskLevel.limited:
        return Level.limited;
      case RiskLevel.none:
        return Level.good;
    }
  }

  static String _riskSubtitle(String lang, RiskLevel risk) {
    switch (risk) {
      case RiskLevel.high:
        return TranslationService.tr(lang, 'desc_additives_high');
      case RiskLevel.moderate:
        return TranslationService.tr(lang, 'desc_additives_mod');
      case RiskLevel.limited:
        return TranslationService.tr(lang, 'desc_additives_limited');
      case RiskLevel.none:
        return TranslationService.tr(lang, 'desc_no_additives');
    }
  }

  static String _resolveDetailSentence(String lang, FactRowData fact) {
    // Check specific detail key first
    final specificKey = 'detail_${fact.id}_${fact.level.name}';
    final specificTry = TranslationService.tr(lang, specificKey);
    if (specificTry != specificKey && specificTry.isNotEmpty) {
      return specificTry;
    }

    // Direct id key try
    final idKey = 'detail_${fact.id}';
    final idTry = TranslationService.tr(lang, idKey);
    if (idTry != idKey && idTry.isNotEmpty) {
      return idTry;
    }

    // Fall back to descKey
    return TranslationService.tr(lang, fact.descKey);
  }
}
