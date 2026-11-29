import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../theme/app_theme.dart';

class TakeawayChips extends StatelessWidget {
  final List<String> takeaways;
  final int score;

  const TakeawayChips({
    super.key,
    required this.takeaways,
    required this.score,
  });

  @override
  Widget build(BuildContext context) {
    if (takeaways.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isGood = score >= 50;
    final primaryColor = isGood ? AppTheme.scoreGood : AppTheme.scoreBad;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: takeaways.take(4).map((text) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.06)
                : primaryColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.12)
                  : primaryColor.withValues(alpha: 0.2),
              width: 0.8,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isGood
                    ? PhosphorIcons.checkCircle(PhosphorIconsStyle.fill)
                    : PhosphorIcons.warningCircle(PhosphorIconsStyle.fill),
                size: 14,
                color: primaryColor,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  text,
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.getTextPrimary(context),
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
