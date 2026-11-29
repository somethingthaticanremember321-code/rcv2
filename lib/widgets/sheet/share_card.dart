import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../models/product_facts.dart';
import '../../models/product_verdict.dart';
import '../../services/translation_service.dart';
import '../../theme/app_theme.dart';
import '../ui/score_dot.dart';

/// Bold, viral editorial story verdict card (9:16-proportioned, RTL-aware).
class ShareCard extends StatelessWidget {
  final ProductFacts facts;
  final ProductVerdict verdict;
  final String lang;

  const ShareCard({
    super.key,
    required this.facts,
    required this.verdict,
    required this.lang,
  });

  static Color _accentForScore(int score) {
    if (score >= 70) return AppTheme.scoreExcellent;
    if (score >= 45) return AppTheme.scorePoor;
    return AppTheme.scoreBad;
  }

  static String _verdictKeyForScore(int score) {
    if (score >= 70) return 'share_verdict_clean';
    if (score >= 45) return 'share_verdict_watch';
    return 'share_verdict_avoid';
  }

  static String _roastFallbackKeyForScore(int score) {
    if (score >= 70) return 'share_roast_fallback_clean';
    if (score >= 45) return 'share_roast_fallback_warn';
    return 'share_roast_fallback_bad';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isRtl = TranslationService.isRtl(lang);
    final score = verdict.score.clamp(0, 100);
    final accentColor = _accentForScore(score);
    final pillTextColor = AppTheme.contrastTextOn(accentColor);

    final cardBg = isDark ? AppTheme.darkSurfaceGroup : AppTheme.lightBg;
    final heroBg = isDark
        ? Colors.white.withValues(alpha: 0.04)
        : const Color(0xFFF7F7FA);
    final rowBg = isDark
        ? Colors.white.withValues(alpha: 0.03)
        : const Color(0xFFFAFAFC);
    final textPrimary =
        isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary;
    final textSecondary =
        isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary;
    final dividerColor = isDark ? AppTheme.darkDivider : AppTheme.lightDivider;

    final hasNegatives = verdict.negatives.isNotEmpty;
    final highlights =
        (hasNegatives ? verdict.negatives : verdict.positives).take(3).toList();

    final rawRoast = verdict.roast?.trim();
    final quoteText = (rawRoast != null && rawRoast.isNotEmpty)
        ? rawRoast
        : TranslationService.tr(lang, _roastFallbackKeyForScore(score));

    final servingLabel =
        (verdict.servingSizeText != null &&
                verdict.servingSizeText!.trim().isNotEmpty)
            ? verdict.servingSizeText!.trim()
            : TranslationService.tr(lang, 'per_100g');

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Container(
        key: const Key('viral_share_card'),
        width: 340,
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: dividerColor, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22.5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top vivid verdict accent strip
              Container(
                height: 8,
                color: accentColor,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header bar: Logo + Wordmark + High-contrast Verdict Pill
                    _buildHeaderBar(
                      textPrimary: textPrimary,
                      accentColor: accentColor,
                      pillTextColor: pillTextColor,
                      verdictLabel:
                          TranslationService.tr(lang, _verdictKeyForScore(score)),
                    ),
                    const SizedBox(height: 16),

                    // Hero block: Product Name, Brand & Crisp Semantic Score Ring
                    _buildHeroBlock(
                      score: score,
                      accentColor: accentColor,
                      heroBg: heroBg,
                      dividerColor: dividerColor,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                      servingLabel: servingLabel,
                    ),
                    const SizedBox(height: 16),

                    // Highlights list (up to 3 negatives or up to 3 positives)
                    if (highlights.isNotEmpty) ...[
                      _buildHighlightsSection(
                        hasNegatives: hasNegatives,
                        highlights: highlights,
                        rowBg: rowBg,
                        dividerColor: dividerColor,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Roast / Editorial Verdict Callout
                    _buildRoastCallout(
                      quoteText: quoteText,
                      accentColor: accentColor,
                      isDark: isDark,
                      textPrimary: textPrimary,
                    ),
                    const SizedBox(height: 16),
                    Divider(height: 1, thickness: 1, color: dividerColor),
                    const SizedBox(height: 12),

                    // Branded Footer
                    _buildFooter(
                      accentColor: accentColor,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderBar({
    required Color textPrimary,
    required Color accentColor,
    required Color pillTextColor,
    required String verdictLabel,
  }) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(7),
                child: Image.asset(
                  'assets/images/yuck_logo.png',
                  width: 28,
                  height: 28,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Yuck!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          flex: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              verdictLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: pillTextColor,
                letterSpacing: 0.6,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroBlock({
    required int score,
    required Color accentColor,
    required Color heroBg,
    required Color dividerColor,
    required Color textPrimary,
    required Color textSecondary,
    required String servingLabel,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: heroBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: dividerColor, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  facts.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                    height: 1.15,
                    letterSpacing: -0.4,
                  ),
                ),
                if (facts.brand.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    facts.brand,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  servingLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 82,
            height: 82,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: CircularProgressIndicator(
                    value: score / 100.0,
                    strokeWidth: 6.5,
                    strokeCap: StrokeCap.round,
                    backgroundColor: accentColor.withValues(alpha: 0.16),
                    valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        '$score/100',
                        maxLines: 1,
                        style: GoogleFonts.outfit(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHighlightsSection({
    required bool hasNegatives,
    required List<FactRowData> highlights,
    required Color rowBg,
    required Color dividerColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final sectionKey = hasNegatives ? 'section_negatives' : 'section_positives';
    final headerIcon = hasNegatives
        ? PhosphorIconsBold.warningCircle
        : PhosphorIconsBold.checkCircle;
    final headerColor =
        hasNegatives ? AppTheme.scoreBad : AppTheme.scoreExcellent;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(headerIcon, size: 15, color: headerColor),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                TranslationService.tr(lang, sectionKey),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: textSecondary,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...highlights.map((item) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: rowBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: dividerColor, width: 1),
              ),
              child: Row(
                children: [
                  ScoreDot(level: item.level, size: 8),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      TranslationService.tr(lang, item.labelKey),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                      ),
                    ),
                  ),
                  if (item.valueText.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Text(
                      item.valueText,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildRoastCallout({
    required String quoteText,
    required Color accentColor,
    required bool isDark,
    required Color textPrimary,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              PhosphorIconsBold.quotes,
              size: 16,
              color: accentColor,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '“$quoteText”',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                fontSize: 12.5,
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w600,
                color: textPrimary,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter({
    required Color accentColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          TranslationService.tr(lang, 'share_cta_footer'),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.outfit(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Icon(
              PhosphorIconsBold.globeSimple,
              size: 14,
              color: accentColor,
            ),
            const SizedBox(width: 5),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                'yuck-5e75e.web.app',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                  letterSpacing: 0.1,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
