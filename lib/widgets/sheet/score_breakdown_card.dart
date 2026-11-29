import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../models/product_verdict.dart';
import '../../services/translation_service.dart';
import '../../theme/app_theme.dart';

class ScoreBreakdownCard extends StatefulWidget {
  final ScoreBreakdown? breakdown;
  final String lang;

  const ScoreBreakdownCard({
    super.key,
    required this.breakdown,
    required this.lang,
  });

  @override
  State<ScoreBreakdownCard> createState() => _ScoreBreakdownCardState();
}

class _ScoreBreakdownCardState extends State<ScoreBreakdownCard> {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    final bd = widget.breakdown;
    if (bd == null) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? const Color(0xFF1B1B1F) : Colors.white;
    final textPrimary = AppTheme.getTextPrimary(context);
    final textSecondary = AppTheme.getTextSecondary(context);
    final dividerColor = AppTheme.getDividerColor(context);

    final totalPts = (bd.nutrition + bd.additives + bd.processing).round().clamp(0, 100);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: dividerColor, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            borderRadius: BorderRadius.circular(10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      PhosphorIcons.chartPieSlice(PhosphorIconsStyle.fill),
                      color: AppTheme.scoreGood,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      TranslationService.tr(widget.lang, 'breakdown_title'),
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Text(
                      '$totalPts/100 pts',
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppTheme.mintFresh : AppTheme.scoreExcellentTextLight,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      _isExpanded ? PhosphorIcons.caretUp(PhosphorIconsStyle.bold) : PhosphorIcons.caretDown(PhosphorIconsStyle.bold),
                      size: 14,
                      color: textSecondary,
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (_isExpanded) ...[
            const SizedBox(height: 14),

            // 1. Nutritional Quality (0..60)
            _buildComponentBar(
              label: TranslationService.tr(widget.lang, 'breakdown_nutrition'),
              current: bd.nutrition,
              max: 60,
              color: const Color(0xFF2ECC71),
              textPrimary: textPrimary,
              textSecondary: textSecondary,
              isDark: isDark,
            ),
            const SizedBox(height: 12),

            // 2. Additives & Safety (0..30)
            _buildComponentBar(
              label: TranslationService.tr(widget.lang, 'breakdown_additives'),
              current: bd.additives,
              max: 30,
              color: const Color(0xFFF39C12),
              textPrimary: textPrimary,
              textSecondary: textSecondary,
              isDark: isDark,
            ),
            const SizedBox(height: 12),

            // 3. Processing Level (0..10)
            _buildComponentBar(
              label: TranslationService.tr(widget.lang, 'breakdown_processing'),
              current: bd.processing,
              max: 10,
              color: const Color(0xFF9B59B6),
              textPrimary: textPrimary,
              textSecondary: textSecondary,
              isDark: isDark,
            ),

            // Fairness Cap Banner
            if (bd.capReasonKey != null && bd.capReasonKey!.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.scoreBad.withValues(alpha: isDark ? 0.15 : 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppTheme.scoreBad.withValues(alpha: 0.3),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      PhosphorIcons.shieldWarning(PhosphorIconsStyle.fill),
                      color: AppTheme.scoreBad,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        TranslationService.tr(widget.lang, bd.capReasonKey!),
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.scoreBad,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildComponentBar({
    required String label,
    required double current,
    required double max,
    required Color color,
    required Color textPrimary,
    required Color textSecondary,
    required bool isDark,
  }) {
    final fraction = (current / max).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: textPrimary,
              ),
            ),
            Text(
              '${current.round()} / ${max.toInt()} pts',
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 6,
            backgroundColor: isDark ? Colors.white10 : Colors.black12,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
