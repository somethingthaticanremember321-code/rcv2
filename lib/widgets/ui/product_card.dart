import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../theme/app_theme.dart';
import 'score_badge.dart';

/// Clean, flat vertical product card for horizontal carousels (e.g. Better Options).
/// Width: 140 px, surface background, radius 12, no heavy shadows.
class ProductCard extends StatelessWidget {
  final String productName;
  final String brand;
  final String? imageUrl;
  final int score;
  final String? verdictWord;
  final bool isCosmetic;
  final VoidCallback? onTap;

  const ProductCard({
    super.key,
    required this.productName,
    this.brand = '',
    this.imageUrl,
    required this.score,
    this.verdictWord,
    this.isCosmetic = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = AppTheme.getSurfaceColor(context);
    final textPrimary = AppTheme.getTextPrimary(context);
    final textSecondary = AppTheme.getTextSecondary(context);
    final dividerColor = AppTheme.getDividerColor(context);

    return Semantics(
      button: true,
      label: '$productName by $brand, score $score out of 100',
      child: Material(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 140,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: dividerColor, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Product Thumbnail
                Container(
                  width: double.infinity,
                  height: 75,
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF222226) : Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: (imageUrl != null && imageUrl!.isNotEmpty)
                        ? CachedNetworkImage(
                            imageUrl: imageUrl!,
                            fit: BoxFit.contain,
                            placeholder: (context, url) => Center(
                              child: SizedBox(
                                width: 16,
                                height: 16,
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
                const SizedBox(height: 8),

                // Product Name
                Text(
                  productName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),

                // Brand
                Text(
                  brand.isNotEmpty ? brand : (isCosmetic ? 'Cosmetic' : 'Food'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 8),

                // Score Badge
                ScoreBadge(
                  score: score,
                  verdictWord: verdictWord,
                  size: ScoreBadgeSize.small,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlaceholderIcon(bool isDark) {
    return Center(
      child: Icon(
        isCosmetic ? PhosphorIcons.sparkle() : PhosphorIcons.bowlFood(),
        color: isDark ? const Color(0xFF55555C) : const Color(0xFFBBBBC4),
        size: 32,
      ),
    );
  }
}
