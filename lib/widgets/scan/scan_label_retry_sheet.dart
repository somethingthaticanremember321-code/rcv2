import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../services/translation_service.dart';
import '../../theme/app_theme.dart';
import '../ui/app_sheet.dart';

/// User choice returned by [ScanLabelRetrySheet].
enum LabelRetryAction {
  retakeCamera,
  pickGallery,
  useEstimate,
  dismissed,
}

class ScanLabelRetrySheet extends StatelessWidget {
  final String productName;
  final bool isCosmetic;
  final String lang;
  final int attempt;
  final int maxAttempts;

  const ScanLabelRetrySheet({
    super.key,
    required this.productName,
    this.isCosmetic = false,
    this.lang = 'en',
    this.attempt = 1,
    this.maxAttempts = 3,
  });

  static Future<LabelRetryAction> show({
    required BuildContext context,
    required String productName,
    bool isCosmetic = false,
    String? lang,
    int attempt = 1,
    int maxAttempts = 3,
  }) async {
    String resolvedLang = lang ?? 'en';
    try {
      if (Hive.isBoxOpen('settings')) {
        resolvedLang =
            Hive.box('settings').get('language', defaultValue: resolvedLang);
      }
    } catch (_) {}

    final result = await AppSheet.show<LabelRetryAction>(
      context: context,
      title: null,
      child: ScanLabelRetrySheet(
        productName: productName,
        isCosmetic: isCosmetic,
        lang: resolvedLang,
        attempt: attempt,
        maxAttempts: maxAttempts,
      ),
    );
    return result ?? LabelRetryAction.dismissed;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = AppTheme.getTextPrimary(context);
    final textSecondary =
        isDark ? const Color(0xFFA1A1AA) : const Color(0xFF52525B);
    final surfaceColor = AppTheme.getSurfaceColor(context);
    final dividerColor = AppTheme.getDividerColor(context);

    final bodyKey =
        isCosmetic ? 'label_retry_lotion_body' : 'label_retry_food_body';
    const accentAmber = Color(0xFFD97706);
    final reachedMax = attempt >= maxAttempts;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: accentAmber.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(
                  PhosphorIconsBold.warningCircle,
                  color: accentAmber,
                  size: 28,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            TranslationService.tr(lang, 'label_retry_title'),
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            reachedMax
                ? TranslationService.tr(lang, 'label_max_retakes_hint')
                : TranslationService.tr(lang, bodyKey),
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 13,
              color: textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          if (!reachedMax) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: dividerColor, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(PhosphorIconsBold.lightbulb,
                          size: 14, color: accentAmber),
                      const SizedBox(width: 6),
                      Text(
                        TranslationService.tr(lang, 'label_retry_tips_title'),
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildTipRow(
                      TranslationService.tr(lang, 'label_retry_tip_1'),
                      textSecondary),
                  const SizedBox(height: 6),
                  _buildTipRow(
                      TranslationService.tr(lang, 'label_retry_tip_2'),
                      textSecondary),
                  const SizedBox(height: 6),
                  _buildTipRow(
                      TranslationService.tr(lang, 'label_retry_tip_3'),
                      textSecondary),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              key: const Key('label_retry_camera_btn'),
              onPressed: () =>
                  Navigator.of(context).pop(LabelRetryAction.retakeCamera),
              icon: const Icon(PhosphorIconsBold.arrowClockwise,
                  size: 18, color: Colors.black),
              label: Text(
                TranslationService.tr(lang, 'label_retry_btn'),
                style: GoogleFonts.outfit(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.mintFresh,
                minimumSize: const Size(double.infinity, 50),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const Key('label_retry_gallery_btn'),
              onPressed: () =>
                  Navigator.of(context).pop(LabelRetryAction.pickGallery),
              icon:
                  Icon(PhosphorIconsBold.image, size: 18, color: textPrimary),
              label: Text(
                TranslationService.tr(lang, 'label_retake_gallery_btn'),
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: textPrimary,
                ),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                padding: const EdgeInsets.symmetric(vertical: 13),
                side: BorderSide(color: dividerColor),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('label_retry_estimate_btn'),
              onPressed: () =>
                  Navigator.of(context).pop(LabelRetryAction.useEstimate),
              style: TextButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
              child: Text(
                TranslationService.tr(lang, 'label_continue_estimate_btn'),
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: textSecondary,
                ),
              ),
            ),
          ] else
            ElevatedButton(
              key: const Key('label_retry_estimate_btn'),
              onPressed: () =>
                  Navigator.of(context).pop(LabelRetryAction.useEstimate),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.mintFresh,
                foregroundColor: Colors.black,
                minimumSize: const Size(double.infinity, 50),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: Text(
                TranslationService.tr(lang, 'label_continue_estimate_btn'),
                style: GoogleFonts.outfit(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTipRow(String text, Color textColor) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(PhosphorIconsBold.dotOutline,
              size: 12, color: Color(0xFFD97706)),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.outfit(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: textColor,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}
