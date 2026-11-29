import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../services/translation_service.dart';
import '../../theme/app_theme.dart';
import '../ui/app_sheet.dart';

/// User choice returned by [ScanLabelPromptSheet].
enum LabelPromptAction {
  captureCamera,
  captureGallery,
  continueEstimate,
  dismissed,
}

class ScanLabelPromptSheet extends StatelessWidget {
  final String productName;
  final bool isCosmetic;
  final String lang;

  const ScanLabelPromptSheet({
    super.key,
    required this.productName,
    this.isCosmetic = false,
    this.lang = 'en',
  });

  static Future<LabelPromptAction> show({
    required BuildContext context,
    required String productName,
    bool isCosmetic = false,
    String? lang,
  }) async {
    String resolvedLang = lang ?? 'en';
    try {
      if (Hive.isBoxOpen('settings')) {
        resolvedLang =
            Hive.box('settings').get('language', defaultValue: resolvedLang);
      }
    } catch (_) {}

    final result = await AppSheet.show<LabelPromptAction>(
      context: context,
      title: null,
      child: ScanLabelPromptSheet(
        productName: productName,
        isCosmetic: isCosmetic,
        lang: resolvedLang,
      ),
    );
    return result ?? LabelPromptAction.dismissed;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = AppTheme.getTextPrimary(context);
    final textSecondary =
        isDark ? const Color(0xFFA1A1AA) : const Color(0xFF52525B);
    final surfaceColor = AppTheme.getSurfaceColor(context);
    final dividerColor = AppTheme.getDividerColor(context);

    final titleKey =
        isCosmetic ? 'label_guide_lotion_title' : 'label_guide_food_title';
    final descKey =
        isCosmetic ? 'label_guide_lotion_desc' : 'label_guide_food_desc';
    final point1Key = isCosmetic ? 'label_look_lotion_1' : 'label_look_food_1';
    final point2Key = isCosmetic ? 'label_look_lotion_2' : 'label_look_food_2';

    final themeColor = isCosmetic ? const Color(0xFFC084FC) : AppTheme.mintFresh;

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
                color: themeColor.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(
                  isCosmetic ? PhosphorIconsBold.drop : PhosphorIconsBold.scan,
                  color: themeColor,
                  size: 28,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            TranslationService.tr(lang, titleKey),
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          if (productName.isNotEmpty)
            Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white10
                      : Colors.black.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  productName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: textPrimary,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),
          Text(
            TranslationService.tr(lang, descKey),
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 13,
              color: textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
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
                    Icon(PhosphorIconsBold.magnifyingGlass,
                        size: 14, color: themeColor),
                    const SizedBox(width: 6),
                    Text(
                      TranslationService.tr(lang, 'label_look_for'),
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _buildCheckRow(TranslationService.tr(lang, point1Key),
                    themeColor, textSecondary),
                const SizedBox(height: 6),
                _buildCheckRow(TranslationService.tr(lang, point2Key),
                    themeColor, textSecondary),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(PhosphorIconsBold.lightbulb,
                        size: 13, color: Colors.amber.shade700),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        TranslationService.tr(lang, 'label_tip_sharp'),
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: textSecondary,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            key: const Key('label_prompt_camera_btn'),
            onPressed: () =>
                Navigator.of(context).pop(LabelPromptAction.captureCamera),
            icon: const Icon(PhosphorIconsBold.camera,
                size: 20, color: Colors.black),
            label: Text(
              TranslationService.tr(lang, 'label_btn_camera'),
              style: GoogleFonts.outfit(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.black,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: themeColor,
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
            key: const Key('label_prompt_gallery_btn'),
            onPressed: () =>
                Navigator.of(context).pop(LabelPromptAction.captureGallery),
            icon:
                Icon(PhosphorIconsBold.image, size: 18, color: textPrimary),
            label: Text(
              TranslationService.tr(lang, 'label_btn_gallery'),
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
            key: const Key('label_prompt_estimate_btn'),
            onPressed: () =>
                Navigator.of(context).pop(LabelPromptAction.continueEstimate),
            style: TextButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
            ),
            child: Text(
              TranslationService.tr(lang, 'continue_estimate_btn'),
              style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckRow(String text, Color accentColor, Color textColor) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(PhosphorIconsBold.checkCircle, size: 14, color: accentColor),
        const SizedBox(width: 8),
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
