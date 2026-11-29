import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../models/product_verdict.dart';
import '../../theme/app_theme.dart';
import 'score_dot.dart';

class FactRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String valueText;
  final Level level;
  final VoidCallback? onTap;

  const FactRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.valueText,
    required this.level,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final surfaceColor = AppTheme.getSurfaceColor(context);
    final textPrimary = AppTheme.getTextPrimary(context);
    final textSecondary = AppTheme.getTextSecondary(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 60,
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
        child: Row(
          children: [
            // 36 px neutral circular icon container
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: surfaceColor,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(
                  icon,
                  size: 18,
                  color: textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Title & Subtitle
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: textSecondary,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Value text
            if (valueText.isNotEmpty) ...[
              Text(
                valueText,
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              const SizedBox(width: 8),
            ],
            // Dot Indicator
            ScoreDot(level: level, size: 10),
            if (onTap != null) ...[
              const SizedBox(width: 6),
              Icon(
                PhosphorIcons.caretRight(PhosphorIconsStyle.bold),
                size: 14,
                color: textSecondary.withValues(alpha: 0.6),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static IconData iconForId(String id) {
    switch (id.toLowerCase()) {
      case 'additives':
        return PhosphorIcons.flask(PhosphorIconsStyle.regular);
      case 'saturated_fat':
      case 'sat_fat':
      case 'fat':
        return PhosphorIcons.drop(PhosphorIconsStyle.regular);
      case 'sugar':
        return PhosphorIcons.cube(PhosphorIconsStyle.regular);
      case 'salt':
      case 'sodium':
        return PhosphorIcons.grains(PhosphorIconsStyle.regular);
      case 'calories':
      case 'energy':
        return PhosphorIcons.flame(PhosphorIconsStyle.regular);
      case 'protein':
        return PhosphorIcons.fish(PhosphorIconsStyle.regular);
      case 'fiber':
      case 'fibre':
        return PhosphorIcons.plant(PhosphorIconsStyle.regular);
      case 'processing':
      case 'nova':
        return PhosphorIcons.factory(PhosphorIconsStyle.regular);
      case 'hormones':
        return PhosphorIcons.dna(PhosphorIconsStyle.regular);
      case 'irritants':
        return PhosphorIcons.warningCircle(PhosphorIconsStyle.regular);
      case 'pores':
        return PhosphorIcons.circlesFour(PhosphorIconsStyle.regular);
      case 'fragrance':
        return PhosphorIcons.flowerLotus(PhosphorIconsStyle.regular);
      case 'skin_helpers':
        return PhosphorIcons.shieldCheck(PhosphorIconsStyle.regular);
      case 'skin_type':
        return PhosphorIcons.sparkle(PhosphorIconsStyle.regular);
      default:
        return PhosphorIcons.info(PhosphorIconsStyle.regular);
    }
  }
}
