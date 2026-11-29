import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../constants/app_info.dart';
import '../../providers/theme_provider.dart';
import '../../providers/user_provider.dart';
import '../../services/feedback_service.dart';
import '../../services/translation_service.dart';
import '../../theme/app_theme.dart';

Future<void> showFeedbackSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _FeedbackBottomSheet(),
  );
}

class _FeedbackBottomSheet extends ConsumerStatefulWidget {
  const _FeedbackBottomSheet();

  @override
  ConsumerState<_FeedbackBottomSheet> createState() => _FeedbackBottomSheetState();
}

class _FeedbackBottomSheetState extends ConsumerState<_FeedbackBottomSheet> {
  final TextEditingController _controller = TextEditingController();
  String _selectedCategory = 'idea';
  bool _submitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit(String lang) async {
    final text = _controller.text.trim();
    if (text.isEmpty || _submitting) return;
    setState(() => _submitting = true);

    final sentRemotely = await FeedbackService.submitFeedback(
      category: _selectedCategory,
      message: text,
      languageCode: lang,
      appVersion: AppInfo.version,
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (sentRemotely) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(TranslationService.tr(lang, 'feedback_thanks_toast')),
          backgroundColor: AppTheme.scoreExcellentTextLight,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Fallback to clean support web page if table/offline unreachable
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(TranslationService.tr(lang, 'feedback_thanks_toast')),
        backgroundColor: AppTheme.scoreExcellentTextLight,
        behavior: SnackBarBehavior.floating,
      ),
    );
    try {
      await launchUrl(
        Uri.parse('https://yuck-5e75e.web.app/'),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final accent = ref.watch(accentThemeProvider).color;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? const Color(0xFF1B1B1F) : Colors.white;
    final textPrimary = AppTheme.getTextPrimary(context);
    final textSecondary = AppTheme.getTextSecondary(context);
    final divider = AppTheme.getDividerColor(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final categories = [
      ('bug', TranslationService.tr(lang, 'feedback_cat_bug'), PhosphorIconsBold.bug),
      ('missing', TranslationService.tr(lang, 'feedback_cat_missing'), PhosphorIconsBold.barcode),
      ('idea', TranslationService.tr(lang, 'feedback_cat_idea'), PhosphorIconsBold.lightbulb),
    ];

    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(top: BorderSide(color: divider)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              TranslationService.tr(lang, 'feedback_sheet_title'),
              style: AppTheme.editorialDisplayStyle(context, fontSize: 22, color: textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              TranslationService.tr(lang, 'feedback_sheet_sub'),
              style: GoogleFonts.outfit(fontSize: 13.5, color: textSecondary, height: 1.4),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categories.map((cat) {
                final selected = _selectedCategory == cat.$1;
                final selectedFg = AppTheme.contrastTextOn(accent);
                return Material(
                  color: selected ? accent : AppTheme.getSurfaceColor(context),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: () => setState(() => _selectedCategory = cat.$1),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 42),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: selected ? accent : divider),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(cat.$3, size: 15, color: selected ? selectedFg : textSecondary),
                          const SizedBox(width: 6),
                          Text(
                            cat.$2,
                            style: GoogleFonts.outfit(
                              fontSize: 12.5,
                              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                              color: selected ? selectedFg : textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              maxLines: 3,
              minLines: 3,
              textCapitalization: TextCapitalization.sentences,
              style: GoogleFonts.outfit(color: textPrimary, fontSize: 14),
              decoration: InputDecoration(
                hintText: TranslationService.tr(lang, 'feedback_input_hint'),
                hintStyle: GoogleFonts.outfit(color: textSecondary, fontSize: 14),
                filled: true,
                fillColor: AppTheme.getSurfaceColor(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: divider),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: divider),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: accent, width: 1.5),
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _controller.text.trim().isEmpty || _submitting
                    ? null
                    : () => _submit(lang),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.scoreExcellentTextLight,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: divider,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(
                        TranslationService.tr(lang, 'feedback_submit_btn'),
                        style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
