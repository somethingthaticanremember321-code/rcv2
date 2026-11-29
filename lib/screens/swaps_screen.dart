import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../models/product_facts.dart';
import '../models/product_verdict.dart';
import '../models/scan_item.dart';
import '../providers/theme_provider.dart';
import '../providers/user_provider.dart';
import '../services/legacy_verdict_adapter.dart';
import '../services/storage_service.dart';
import '../services/translation_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui/score_badge.dart';
import 'product_sheet.dart';
import 'paywall_screen.dart';

class SwapPair {
  final ScanItem original;
  final Alternative alternative;

  const SwapPair({
    required this.original,
    required this.alternative,
  });
}

/// SwapsScreen collects personalized healthy alternatives discovered from the user's scans.
class SwapsScreen extends ConsumerWidget {
  final VoidCallback? onNavigateScan;

  const SwapsScreen({
    super.key,
    this.onNavigateScan,
  });

  List<SwapPair> _extractSwaps(List<ScanItem> history) {
    final List<SwapPair> swaps = [];
    final Set<String> seenAltNames = {};

    for (final item in history) {
      final s100 = item.score100 > 0 ? item.score100 : (item.healthScore * 10).round().clamp(0, 100);
      final verdict = LegacyVerdictAdapter.fromV1(item.aiResult, legacyScore100: s100);

      for (final alt in verdict.alternatives) {
        final key = alt.name.trim().toLowerCase();
        if (key.isNotEmpty && !seenAltNames.contains(key) && alt.score > s100) {
          seenAltNames.add(key);
          swaps.add(SwapPair(original: item, alternative: alt));
        }
      }
    }

    // Sort by alternative score descending
    swaps.sort((a, b) => b.alternative.score.compareTo(a.alternative.score));
    return swaps;
  }

  void _openSwapSheet(BuildContext context, SwapPair pair, String lang, WidgetRef ref) {
    final userPlan = ref.read(userPlanProvider);
    final isPro = userPlan == UserPlan.pro || userPlan == UserPlan.yearly;
    if (!isPro) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const PaywallScreen()));
      return;
    }
    final isCosmetic = pair.original.isCosmetic;
    final facts = ProductFacts(
      name: pair.alternative.name,
      brand: pair.alternative.brand,
      barcode: '',
      imageUrl: pair.alternative.imageUrl,
      category: isCosmetic ? ProductCategory.cosmetic : ProductCategory.food,
    );

    final overviewText = (pair.alternative.reasonKey != null && pair.alternative.reasonKey!.isNotEmpty)
        ? TranslationService.tr(lang, pair.alternative.reasonKey!)
        : 'A healthier, cleaner alternative to ${pair.original.productName}.';

    final verdict = ProductVerdict(
      score: pair.alternative.score,
      verdict: pair.alternative.verdict,
      overview: overviewText,
      isCosmetic: isCosmetic,
      alternatives: const [],
    );

    ProductSheet.show(
      context: context,
      facts: facts,
      verdict: verdict,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final history = ref.watch(storageProvider);
    final accent = ref.watch(accentThemeProvider).color;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final textPrimary = AppTheme.getTextPrimary(context);
    final textSecondary = AppTheme.getTextSecondary(context);
    final surfaceColor = AppTheme.getSurfaceColor(context);
    final dividerColor = AppTheme.getDividerColor(context);

    final swaps = _extractSwaps(history);

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      appBar: AppBar(
        title: Text(
          TranslationService.tr(lang, 'swaps_title'),
          style: GoogleFonts.outfit(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
        backgroundColor: AppTheme.getBackgroundColor(context),
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: swaps.isEmpty
          ? _buildEmptyState(context, lang, accent, textPrimary, textSecondary, surfaceColor, dividerColor)
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              itemCount: swaps.length,
              itemBuilder: (context, index) {
                final pair = swaps[index];
                return _buildSwapCard(
                  context,
                  ref,
                  pair,
                  lang,
                  accent,
                  isDark,
                  textPrimary,
                  textSecondary,
                  surfaceColor,
                  dividerColor,
                );
              },
            ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    String lang,
    Color accent,
    Color textPrimary,
    Color textSecondary,
    Color surfaceColor,
    Color dividerColor,
  ) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: surfaceColor,
                shape: BoxShape.circle,
                border: Border.all(color: dividerColor),
              ),
              child: Icon(
                PhosphorIcons.arrowsLeftRight(PhosphorIconsStyle.bold),
                size: 36,
                color: accent,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              TranslationService.tr(lang, 'swaps_empty_title'),
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              TranslationService.tr(lang, 'swaps_empty_subtitle'),
              style: GoogleFonts.outfit(
                fontSize: 14,
                color: textSecondary,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              onPressed: onNavigateScan,
              icon: Icon(PhosphorIcons.barcode(PhosphorIconsStyle.bold), size: 18),
              label: Text(
                TranslationService.tr(lang, 'swaps_scan_btn'),
                style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSwapCard(
    BuildContext context,
    WidgetRef ref,
    SwapPair pair,
    String lang,
    Color accent,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
    Color surfaceColor,
    Color dividerColor,
  ) {
    final origScore = pair.original.score100 > 0
        ? pair.original.score100
        : (pair.original.healthScore * 10).round().clamp(0, 100);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: dividerColor),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openSwapSheet(context, pair, lang, ref),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top context line: "You scanned X (● score)"
              Row(
                children: [
                  Icon(PhosphorIcons.arrowBendDownRight(PhosphorIconsStyle.bold), size: 14, color: textSecondary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${TranslationService.tr(lang, 'swaps_scanned_label')}: ${pair.original.productName} ($origScore/100)',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Better option item row
              Row(
                children: [
                  // Image
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1C1C20) : const Color(0xFFF4F1EA),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: dividerColor),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(9),
                      child: (pair.alternative.imageUrl != null && pair.alternative.imageUrl!.isNotEmpty)
                          ? CachedNetworkImage(
                              imageUrl: pair.alternative.imageUrl!,
                              fit: BoxFit.contain,
                              placeholder: (_, __) => const Center(
                                child: SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 1.5),
                                ),
                              ),
                              errorWidget: (_, __, ___) => Icon(
                                pair.original.isCosmetic ? PhosphorIcons.drop(PhosphorIconsStyle.fill) : PhosphorIcons.forkKnife(PhosphorIconsStyle.fill),
                                size: 22,
                                color: textSecondary,
                              ),
                            )
                          : Icon(
                              pair.original.isCosmetic ? PhosphorIcons.drop(PhosphorIconsStyle.fill) : PhosphorIcons.forkKnife(PhosphorIconsStyle.fill),
                              size: 22,
                              color: textSecondary,
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Name and brand
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pair.alternative.name,
                          style: GoogleFonts.outfit(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (pair.alternative.brand.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            pair.alternative.brand,
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              color: textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Score Badge
                  ScoreBadge(
                    score: pair.alternative.score,
                    size: ScoreBadgeSize.small,
                  ),
                  const SizedBox(width: 4),
                  Icon(PhosphorIcons.caretRight(PhosphorIconsStyle.bold), size: 16, color: textSecondary),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
