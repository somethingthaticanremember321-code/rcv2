import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../models/product_facts.dart';
import '../../models/product_verdict.dart';
import '../../theme/app_theme.dart';
import '../ui/score_badge.dart';

/// Mini result card that slides up from the bottom when a product is scanned (12.4).
///
/// Features:
/// - Drag handle
/// - 64px packshot image
/// - Product name & brand
/// - ScoreBadge with dot, score out of 100, and verdict label
/// - Tap or swipe up -> opens ProductSheet
/// - Swipe down -> dismisses and resumes scanning
class MiniResultCard extends StatefulWidget {
  final ProductFacts facts;
  final ProductVerdict verdict;
  final VoidCallback onTap;
  final VoidCallback onDismiss;
  final bool isEnriching;

  const MiniResultCard({
    super.key,
    required this.facts,
    required this.verdict,
    required this.onTap,
    required this.onDismiss,
    this.isEnriching = false,
  });

  @override
  State<MiniResultCard> createState() => _MiniResultCardState();
}

class _MiniResultCardState extends State<MiniResultCard> {
  double _dragDistance = 0.0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF18181B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF18181B);
    final subColor = isDark ? const Color(0xFFA1A1AA) : const Color(0xFF71717A);

    return GestureDetector(
      onTap: widget.onTap,
      onVerticalDragUpdate: (details) {
        _dragDistance += details.primaryDelta ?? 0.0;
      },
      onVerticalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0.0;
        if (velocity < -150 || _dragDistance < -50) {
          // Swiped up -> open full sheet
          widget.onTap();
        } else if (velocity > 150 || _dragDistance > 50) {
          // Swiped down -> dismiss card and resume scan
          widget.onDismiss();
        }
        _dragDistance = 0.0;
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.1)
                : Colors.black.withValues(alpha: 0.08),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.12),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              margin: const EdgeInsets.only(top: 8, bottom: 4),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.black12,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
              child: Row(
                children: [
                  // Product Thumbnail (64px)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 64,
                      height: 64,
                      color: isDark ? const Color(0xFF27272A) : const Color(0xFFF4F4F5),
                      child: widget.facts.imageUrl != null && widget.facts.imageUrl!.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: widget.facts.imageUrl!,
                              fit: BoxFit.contain,
                              errorWidget: (_, __, ___) => Icon(
                                widget.facts.category == ProductCategory.cosmetic
                                    ? PhosphorIcons.sparkle()
                                    : PhosphorIcons.package(),
                                color: subColor,
                                size: 28,
                              ),
                            )
                          : Icon(
                              widget.facts.category == ProductCategory.cosmetic
                                  ? PhosphorIcons.sparkle()
                                  : PhosphorIcons.package(),
                              color: subColor,
                              size: 28,
                            ),
                    ),
                  ),

                  const SizedBox(width: 14),

                  // Middle info: Name, Brand, ScoreBadge
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.facts.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: textColor,
                            height: 1.2,
                          ),
                        ),
                        if (widget.facts.brand.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              widget.facts.brand,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: subColor,
                              ),
                            ),
                          ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            ScoreBadge(
                              score: widget.verdict.score,
                            ),
                            const SizedBox(width: 8),
                            if (widget.isEnriching)
                              Expanded(
                                child: Text(
                                  'Analyzing details...',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.mintFresh,
                                  ),
                                ),
                              )
                            else if (widget.verdict.negatives.isNotEmpty)
                              Expanded(
                                child: Text(
                                  '${widget.verdict.negatives.length} concern${widget.verdict.negatives.length == 1 ? '' : 's'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.scoreBad,
                                  ),
                                ),
                              )
                            else
                              Expanded(
                                child: Text(
                                  'Tap for details',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: subColor,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Expand chevron
                  Container(
                    margin: const EdgeInsets.only(left: 8),
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                    ),
                    child: Icon(
                      PhosphorIcons.caretUp(PhosphorIconsStyle.bold),
                      size: 16,
                      color: subColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
