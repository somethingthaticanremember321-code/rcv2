import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../theme/app_theme.dart';
import 'score_badge.dart';

class ProductTile extends StatelessWidget {
  final String productName;
  final String brand;
  final String? imageUrl;
  final int score;
  final String? verdictWord;
  final bool isCosmetic;
  final String? subtitle;
  final VoidCallback? onTap;

  const ProductTile({
    super.key,
    required this.productName,
    this.brand = '',
    this.imageUrl,
    required this.score,
    this.verdictWord,
    this.isCosmetic = false,
    this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = AppTheme.getSurfaceColor(context);
    final textPrimary = AppTheme.getTextPrimary(context);
    final textSecondary = AppTheme.getTextSecondary(context);
    final dividerColor = AppTheme.getDividerColor(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            // 48 px Packshot Image
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: dividerColor, width: 1),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: (imageUrl != null && imageUrl!.isNotEmpty)
                    ? CachedNetworkImage(
                        imageUrl: imageUrl!,
                        fit: BoxFit.contain,
                        placeholder: (context, url) => Center(
                          child: SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 1.5,
                              color: AppTheme.scoreGood,
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => _buildPlaceholderIcon(isDark),
                      )
                    : _buildPlaceholderIcon(isDark),
              ),
            ),
            const SizedBox(width: 12),
            // Name & Brand / Subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    productName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle ?? (brand.isNotEmpty ? brand : (isCosmetic ? 'Cosmetic' : 'Food')),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Small Score Badge
            ScoreBadge(
              score: score,
              verdictWord: verdictWord,
              size: ScoreBadgeSize.small,
            ),
            const SizedBox(width: 4),
            Icon(
              PhosphorIcons.caretRight(PhosphorIconsStyle.bold),
              size: 14,
              color: textSecondary.withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholderIcon(bool isDark) {
    return Center(
      child: Icon(
        isCosmetic
            ? PhosphorIcons.drop(PhosphorIconsStyle.regular)
            : PhosphorIcons.forkKnife(PhosphorIconsStyle.regular),
        color: isDark ? Colors.white24 : Colors.black26,
        size: 22,
      ),
    );
  }
}
