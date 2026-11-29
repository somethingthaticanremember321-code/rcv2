import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../data/additive_risk.dart';
import '../../models/product_facts.dart';
import '../../services/translation_service.dart';
import '../../theme/app_theme.dart';

class AdditiveCard extends StatefulWidget {
  final List<AdditiveFact> additives;
  final String lang;

  const AdditiveCard({
    super.key,
    required this.additives,
    required this.lang,
  });

  @override
  State<AdditiveCard> createState() => _AdditiveCardState();
}

class _AdditiveCardState extends State<AdditiveCard> {
  final Set<int> _expandedIndices = <int>{};

  @override
  Widget build(BuildContext context) {
    if (widget.additives.isEmpty) return const SizedBox.shrink();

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
                PhosphorIcons.flask(PhosphorIconsStyle.fill),
                color: AppTheme.scorePoor,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                '${TranslationService.tr(widget.lang, 'additives_title')} (${widget.additives.length})',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.additives.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final additive = widget.additives[index];
              final isExpanded = _expandedIndices.contains(index);
              final meta = AdditiveDatabase.getMetadata(
                additive.code.isNotEmpty ? additive.code : additive.name,
              );

              return _buildAdditiveTile(
                additive: additive,
                meta: meta,
                isExpanded: isExpanded,
                onTap: () {
                  setState(() {
                    if (isExpanded) {
                      _expandedIndices.remove(index);
                    } else {
                      _expandedIndices.add(index);
                    }
                  });
                },
                isDark: isDark,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAdditiveTile({
    required AdditiveFact additive,
    required AdditiveMetadata? meta,
    required bool isExpanded,
    required VoidCallback onTap,
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    Color riskColor;
    String riskLabel;
    switch (additive.risk) {
      case RiskLevel.high:
        riskColor = AppTheme.scoreBad;
        riskLabel = 'High risk';
        break;
      case RiskLevel.moderate:
        riskColor = AppTheme.scorePoor;
        riskLabel = 'Moderate risk';
        break;
      case RiskLevel.limited:
        riskColor = AppTheme.riskLimited;
        riskLabel = 'Low risk';
        break;
      case RiskLevel.none:
        riskColor = AppTheme.scoreGood;
        riskLabel = 'Safe';
        break;
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.02),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isExpanded ? riskColor.withValues(alpha: 0.3) : Colors.transparent,
            width: 0.8,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (additive.code.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: riskColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      additive.code.toUpperCase(),
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: riskColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    additive.name.isNotEmpty ? additive.name : additive.code,
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
                    ),
                  ),
                ),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: riskColor, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
                Icon(
                  isExpanded ? PhosphorIcons.caretUp(PhosphorIconsStyle.bold) : PhosphorIcons.caretDown(PhosphorIconsStyle.bold),
                  size: 14,
                  color: textSecondary,
                ),
              ],
            ),

            if (isExpanded) ...[
              const SizedBox(height: 10),
              Divider(height: 1, color: isDark ? Colors.white10 : Colors.black12),
              const SizedBox(height: 10),

              if (meta != null) ...[
                // Role in food
                _buildInfoRow(
                  label: TranslationService.tr(widget.lang, 'additive_purpose_label'),
                  value: TranslationService.tr(widget.lang, meta.purposeKey),
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
                const SizedBox(height: 8),
                // Health context
                _buildInfoRow(
                  label: TranslationService.tr(widget.lang, 'additive_concern_label'),
                  value: TranslationService.tr(widget.lang, meta.concernKey),
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
                const SizedBox(height: 8),
                // EU Status Badge
                Row(
                  children: [
                    Text(
                      '${TranslationService.tr(widget.lang, 'additive_status_label')}: ',
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: textSecondary,
                      ),
                    ),
                    _buildEuStatusBadge(meta.euStatusKey, isDark),
                  ],
                ),
              ] else ...[
                Text(
                  'Risk evaluation: $riskLabel',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: textSecondary,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow({
    required String label,
    required String value,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: GoogleFonts.outfit(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: textSecondary,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.outfit(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: textPrimary,
            height: 1.35,
          ),
        ),
      ],
    );
  }

  Widget _buildEuStatusBadge(String statusKey, bool isDark) {
    Color badgeColor = AppTheme.mintFresh;
    if (statusKey.contains('banned')) {
      badgeColor = AppTheme.scoreBad;
    } else if (statusKey.contains('warning')) {
      badgeColor = AppTheme.scorePoor;
    } else if (statusKey.contains('restricted')) {
      badgeColor = AppTheme.riskLimited;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: isDark ? 0.2 : 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: badgeColor.withValues(alpha: 0.4), width: 0.7),
      ),
      child: Text(
        TranslationService.tr(widget.lang, statusKey),
        style: GoogleFonts.outfit(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: badgeColor,
        ),
      ),
    );
  }
}
