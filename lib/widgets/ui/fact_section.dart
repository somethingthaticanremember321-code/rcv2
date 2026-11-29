import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import 'fact_row.dart';

class FactSection extends StatelessWidget {
  final String title;
  final String? basisText;
  final List<FactRow> rows;
  final String? emptyMessage;

  const FactSection({
    super.key,
    required this.title,
    this.basisText,
    required this.rows,
    this.emptyMessage,
  });

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty && (emptyMessage == null || emptyMessage!.isEmpty)) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = AppTheme.getTextPrimary(context);
    final textSecondary = AppTheme.getTextSecondary(context);
    final dividerColor = AppTheme.getDividerColor(context);
    final cardBg = isDark ? const Color(0xFF1B1B1F) : Colors.white;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header Row
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 4, end: 4, bottom: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                title,
                style: GoogleFonts.outfit(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              if (basisText != null && basisText!.isNotEmpty)
                Text(
                  basisText!,
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: textSecondary,
                  ),
                ),
            ],
          ),
        ),
        // Grouped Card Container
        Container(
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: dividerColor, width: 1),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: rows.isEmpty && emptyMessage != null
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Text(
                      emptyMessage!,
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        color: textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    itemCount: rows.length,
                    separatorBuilder: (context, index) => Divider(
                      height: 1,
                      thickness: 1,
                      indent: 56, // Inset divider to start after the circular icon
                      color: dividerColor,
                    ),
                    itemBuilder: (context, index) => rows[index],
                  ),
          ),
        ),
      ],
    );
  }
}
