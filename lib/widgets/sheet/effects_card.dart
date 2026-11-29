import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../data/effect_rules.dart';
import '../../models/product_facts.dart';
import '../../models/product_verdict.dart';
import '../../services/translation_service.dart';
import '../../theme/app_theme.dart';

class EffectsCard extends StatelessWidget {
  final ProductFacts facts;
  final String lang;

  const EffectsCard({
    super.key,
    required this.facts,
    required this.lang,
  });

  @override
  Widget build(BuildContext context) {
    final effects = EffectRules.evaluate(facts);
    if (effects.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? const Color(0xFF1B1B1F) : Colors.white;
    final textPrimary = AppTheme.getTextPrimary(context);
    final textSecondary = AppTheme.getTextSecondary(context);
    final dividerColor = AppTheme.getDividerColor(context);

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
            children: [
              Icon(
                PhosphorIcons.heartbeat(PhosphorIconsStyle.fill),
                color: AppTheme.mintFresh,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                TranslationService.tr(lang, 'effects_title'),
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Effects list
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: effects.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final effect = effects[index];
              return _buildEffectRow(context, effect, isDark, textPrimary, textSecondary);
            },
          ),
          const SizedBox(height: 12),

          // Disclaimer
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                PhosphorIcons.info(PhosphorIconsStyle.regular),
                size: 13,
                color: textSecondary.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  TranslationService.tr(lang, 'effects_disclaimer'),
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: textSecondary.withValues(alpha: 0.7),
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEffectRow(
    BuildContext context,
    BodyEffect effect,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
  ) {
    Color levelColor;
    switch (effect.level) {
      case Level.bad:
        levelColor = AppTheme.scoreBad;
        break;
      case Level.moderate:
        levelColor = AppTheme.scorePoor;
        break;
      case Level.limited:
        levelColor = AppTheme.riskLimited;
        break;
      case Level.good:
        levelColor = AppTheme.scoreGood;
        break;
    }

    final titleKey = '${effect.key}_title';
    final descKey = '${effect.key}_desc';
    final title = TranslationService.tr(lang, titleKey);
    final desc = TranslationService.tr(lang, descKey);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: levelColor.withValues(alpha: isDark ? 0.08 : 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: levelColor.withValues(alpha: isDark ? 0.2 : 0.15),
          width: 0.8,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: levelColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _iconFor(effect.icon),
              size: 15,
              color: levelColor,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  desc,
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconFor(String iconName) {
    switch (iconName) {
      case 'lightning':
        return PhosphorIcons.lightning(PhosphorIconsStyle.fill);
      case 'batteryCharging':
        return PhosphorIcons.batteryCharging(PhosphorIconsStyle.fill);
      case 'drop':
        return PhosphorIcons.drop(PhosphorIconsStyle.fill);
      case 'grain':
        return PhosphorIcons.dotsThreeOutline(PhosphorIconsStyle.fill);
      case 'barbell':
        return PhosphorIcons.barbell(PhosphorIconsStyle.fill);
      case 'warning':
        return PhosphorIcons.warning(PhosphorIconsStyle.fill);
      case 'factory':
        return PhosphorIcons.factory(PhosphorIconsStyle.fill);
      default:
        return PhosphorIcons.info(PhosphorIconsStyle.fill);
    }
  }
}
