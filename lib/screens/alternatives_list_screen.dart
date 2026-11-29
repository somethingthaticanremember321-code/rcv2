import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../models/product_facts.dart';
import '../models/product_verdict.dart';
import '../providers/user_provider.dart';
import '../services/scan_controller.dart';
import '../services/translation_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui/product_tile.dart';
import 'product_sheet.dart';
import 'paywall_screen.dart';

/// Full screen view showing all healthier alternative products
class AlternativesListScreen extends ConsumerWidget {
  final List<Alternative> alternatives;
  final bool isCosmetic;

  const AlternativesListScreen({
    super.key,
    required this.alternatives,
    this.isCosmetic = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    String lang = 'en';
    try {
      lang = ref.watch(languageProvider);
    } catch (_) {
      lang = 'en';
    }

    final bgColor = AppTheme.getBackgroundColor(context);
    final textPrimary = AppTheme.getTextPrimary(context);
    final textSecondary = AppTheme.getTextSecondary(context);
    final dividerColor = AppTheme.getDividerColor(context);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            PhosphorIcons.arrowLeft(PhosphorIconsStyle.bold),
            color: textPrimary,
          ),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          TranslationService.tr(lang, 'alternatives_title'),
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: textPrimary,
          ),
        ),
      ),
      body: alternatives.isEmpty
          ? Center(
              child: Text(
                TranslationService.tr(lang, 'empty_positives'),
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  color: textSecondary,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              itemCount: alternatives.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                thickness: 1,
                indent: 64,
                color: dividerColor,
              ),
              itemBuilder: (context, index) {
                final alt = alternatives[index];
                return ProductTile(
                  productName: alt.name,
                  brand: alt.brand,
                  imageUrl: alt.imageUrl,
                  score: alt.score,
                  verdictWord: AppTheme.verdictFor(alt.score),
                  isCosmetic: isCosmetic,
                  subtitle: alt.reasonKey != null
                      ? TranslationService.tr(lang, alt.reasonKey!)
                      : null,
                  onTap: () async {
                    final userPlan = ref.read(userPlanProvider);
                    final isPro = userPlan == UserPlan.pro || userPlan == UserPlan.yearly;
                    if (!isPro) {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const PaywallScreen()));
                      return;
                    }
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '${TranslationService.tr(lang, 'loading_analyzing_product')} (${alt.name})...',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                    await ref.read(scanControllerProvider.notifier).lookupAlternative(
                      alt.name,
                      category: isCosmetic ? ProductCategory.cosmetic : ProductCategory.food,
                    );
                    if (context.mounted) {
                      final nextState = ref.read(scanControllerProvider);
                      if (nextState.facts != null && nextState.verdict != null) {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ProductSheet(
                              facts: nextState.facts!,
                              verdict: nextState.verdict!,
                            ),
                          ),
                        );
                      }
                    }
                  },
                );
              },
            ),
    );
  }
}
