import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/macro_split.dart';
import '../../models/product_facts.dart';
import '../../services/translation_service.dart';
import '../../theme/app_theme.dart';

class EnergySplitBar extends StatelessWidget {
  final MacroSplit split;
  final NutritionPer100? nutrition;
  final String lang;

  const EnergySplitBar({
    super.key,
    required this.split,
    this.nutrition,
    required this.lang,
  });

  static const Color carbColor = Color(0xFFF39C12);
  static const Color fatColor = Color(0xFFE74C3C);
  static const Color proteinColor = Color(0xFF2ECC71);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? const Color(0xFF1B1B1F) : Colors.white;
    final textPrimary = AppTheme.getTextPrimary(context);
    final textSecondary = AppTheme.getTextSecondary(context);
    final dividerColor = AppTheme.getDividerColor(context);

    final carbPercent = (split.carbPct * 100).round();
    final fatPercent = (split.fatPct * 100).round();
    final proteinPercent = (split.proteinPct * 100).round();

    final sugarSub = (split.sugarShareOfCarbs * 100).round();
    final satSub = (split.satShareOfFat * 100).round();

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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                TranslationService.tr(lang, 'macro_energy_split'),
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              if (nutrition?.kcal != null)
                Text(
                  '${nutrition!.kcal!.round()} kcal',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Segmented Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 10,
              child: Row(
                children: [
                  if (split.carbPct > 0)
                    Expanded(
                      flex: (split.carbPct * 1000).toInt().clamp(1, 1000),
                      child: Container(color: carbColor),
                    ),
                  if (split.fatPct > 0)
                    Expanded(
                      flex: (split.fatPct * 1000).toInt().clamp(1, 1000),
                      child: Container(color: fatColor),
                    ),
                  if (split.proteinPct > 0)
                    Expanded(
                      flex: (split.proteinPct * 1000).toInt().clamp(1, 1000),
                      child: Container(color: proteinColor),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Macro legend
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildMacroItem(
                label: TranslationService.tr(lang, 'macro_carbs'),
                pct: carbPercent,
                grams: nutrition?.carbsG,
                color: carbColor,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              _buildMacroItem(
                label: TranslationService.tr(lang, 'macro_fat'),
                pct: fatPercent,
                grams: nutrition?.fatG,
                color: fatColor,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              _buildMacroItem(
                label: TranslationService.tr(lang, 'macro_protein'),
                pct: proteinPercent,
                grams: nutrition?.proteinG,
                color: proteinColor,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
            ],
          ),

          // Sub-shares (Sugar % of carbs / Sat Fat % of fat)
          if (sugarSub > 10 || satSub > 10) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (sugarSub > 10)
                  _buildSubChip(
                    text: TranslationService.tr(lang, 'macro_sugar_of_carbs').replaceAll('{p}', '$sugarSub'),
                    color: carbColor,
                    isDark: isDark,
                  ),
                if (satSub > 10)
                  _buildSubChip(
                    text: TranslationService.tr(lang, 'macro_sat_fat_of_fat').replaceAll('{p}', '$satSub'),
                    color: fatColor,
                    isDark: isDark,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMacroItem({
    required String label,
    required int pct,
    double? grams,
    required Color color,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$label $pct%',
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
            if (grams != null)
              Text(
                '${grams.toStringAsFixed(1)}g',
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: textSecondary,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildSubChip({
    required String text,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.15 : 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 0.8),
      ),
      child: Text(
        text,
        style: GoogleFonts.outfit(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
