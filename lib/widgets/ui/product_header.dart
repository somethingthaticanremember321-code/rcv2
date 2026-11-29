import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../theme/app_theme.dart';
import 'score_badge.dart';

class ProductHeader extends StatelessWidget {
  final String productName;
  final String brand;
  final String? imageUrl;
  final int score;
  final String? verdictWord;
  final bool isCosmetic;
  final VoidCallback? onInfoTap;
  final String? dietWarningChip;
  final String? lang;

  const ProductHeader({
    super.key,
    required this.productName,
    this.brand = '',
    this.imageUrl,
    required this.score,
    this.verdictWord,
    this.isCosmetic = false,
    this.onInfoTap,
    this.dietWarningChip,
    this.lang,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = AppTheme.getSurfaceColor(context);
    final textPrimary = AppTheme.getTextPrimary(context);
    final textSecondary = AppTheme.getTextSecondary(context);
    final dividerColor = AppTheme.getDividerColor(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Packshot Thumbnail (72x72)
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: dividerColor, width: 1),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: (imageUrl != null && imageUrl!.isNotEmpty)
                    ? CachedNetworkImage(
                        imageUrl: imageUrl!,
                        fit: BoxFit.contain,
                        placeholder: (context, url) => Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.scoreGood,
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => _buildPlaceholderIcon(isDark),
                      )
                    : _buildPlaceholderIcon(isDark),
              ),
            ),
            const SizedBox(width: 14),
            // Product Name, Brand & Score Row
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    productName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                      height: 1.2,
                    ),
                  ),
                  if (brand.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      brand,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      ScoreBadge(
                        score: score,
                        verdictWord: verdictWord,
                        size: ScoreBadgeSize.large,
                        lang: lang,
                        animate: true,
                      ),
                      if (onInfoTap != null) ...[
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: onInfoTap,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              PhosphorIcons.info(PhosphorIconsStyle.bold),
                              size: 16,
                              color: textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        if (dietWarningChip != null && dietWarningChip!.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.scoreBad.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.scoreBad.withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  PhosphorIcons.warningCircle(PhosphorIconsStyle.fill),
                  size: 14,
                  color: AppTheme.scoreBad,
                ),
                const SizedBox(width: 6),
                Text(
                  dietWarningChip!,
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.scoreBad,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPlaceholderIcon(bool isDark) {
    return Center(
      child: Icon(
        isCosmetic
            ? PhosphorIcons.drop(PhosphorIconsStyle.regular)
            : PhosphorIcons.forkKnife(PhosphorIconsStyle.regular),
        color: isDark ? Colors.white30 : Colors.black26,
        size: 32,
      ),
    );
  }
}
