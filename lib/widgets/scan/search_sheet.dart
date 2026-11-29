import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../providers/user_provider.dart';
import '../../services/offline_db_service.dart';
import '../../services/rate_limiter.dart';
import '../../services/translation_service.dart';
import '../../theme/app_theme.dart';
import '../ui/app_sheet.dart';

/// Manual Search Sheet (12.7)
///
/// Features:
/// - Single search text field
/// - Live debounced suggestions from `OfflineDBService.searchProducts` (up to 20 results)
/// - Submitting free text runs rate-limited query lookup
/// - Expandable "Add ingredients (optional)" link
class SearchSheet extends ConsumerStatefulWidget {
  final ValueChanged<String> onSelectBarcode;
  final void Function(String name, String? ingredients) onSubmitName;

  const SearchSheet({
    super.key,
    required this.onSelectBarcode,
    required this.onSubmitName,
  });

  static Future<void> show({
    required BuildContext context,
    required ValueChanged<String> onSelectBarcode,
    required void Function(String name, String? ingredients) onSubmitName,
  }) {
    return AppSheet.show<void>(
      context: context,
      title: null,
      child: SearchSheet(
        onSelectBarcode: onSelectBarcode,
        onSubmitName: onSubmitName,
      ),
    );
  }

  @override
  ConsumerState<SearchSheet> createState() => _SearchSheetState();
}

class _SearchSheetState extends ConsumerState<SearchSheet> {
  static final ClientRateLimiter _submitLimiter = ClientRateLimiter(
    cooldown: const Duration(seconds: 3),
    maxPerWindow: 10,
    window: const Duration(minutes: 1),
  );

  final TextEditingController _queryController = TextEditingController();
  final TextEditingController _ingredientsController = TextEditingController();
  Timer? _debounce;
  int _searchSeq = 0;
  List<Map<String, dynamic>> _suggestions = [];
  bool _showIngredients = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _queryController.dispose();
    _ingredientsController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String text) {
    _debounce?.cancel();
    final query = text.trim();
    final seq = ++_searchSeq;
    if (query.isEmpty) {
      setState(() {
        _suggestions = [];
      });
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 250), () async {
      final results = await OfflineDBService.searchProducts(query, limit: 20);
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _suggestions = results;
      });
    });
  }

  void _submit() {
    final name = _queryController.text.trim();
    if (name.isEmpty) return;

    if (!_submitLimiter.tryAcquire()) {
      final lang = ref.read(languageProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(TranslationService.tr(lang, 'rate_limit_cooldown')),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final ingredients = _ingredientsController.text.trim();
    widget.onSubmitName(name, ingredients.isNotEmpty ? ingredients : null);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF18181B);
    final subColor = isDark ? const Color(0xFFA1A1AA) : const Color(0xFF52525B);
    final borderColor = isDark ? Colors.white12 : Colors.black12;

    return SingleChildScrollView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _queryController,
            autofocus: true,
            maxLength: 120,
            buildCounter: (_,
                    {required currentLength,
                    required isFocused,
                    maxLength}) =>
                null,
            style: TextStyle(
                color: textColor, fontSize: 16, fontWeight: FontWeight.w600),
            textInputAction: TextInputAction.search,
            onChanged: _onQueryChanged,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              hintText: TranslationService.tr(lang, 'search_hint'),
              hintStyle: TextStyle(color: subColor),
              prefixIcon: Icon(PhosphorIcons.magnifyingGlass(),
                  color: subColor, size: 20),
              suffixIcon: _queryController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      constraints:
                          const BoxConstraints(minWidth: 48, minHeight: 48),
                      onPressed: () {
                        _queryController.clear();
                        _onQueryChanged('');
                      },
                    )
                  : null,
              filled: true,
              fillColor:
                  isDark ? const Color(0xFF27272A) : const Color(0xFFF4F4F5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: borderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: borderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide:
                    const BorderSide(color: AppTheme.scoreExcellent, width: 1.5),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
          const SizedBox(height: 10),
          if (!_showIngredients)
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => _showIngredients = true),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(PhosphorIcons.plusCircle(),
                          size: 15, color: AppTheme.scoreExcellent),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          TranslationService.tr(lang, 'search_add_ingredients'),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.scoreExcellent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: TextField(
                controller: _ingredientsController,
                maxLines: 2,
                maxLength: 1500,
                buildCounter: (_,
                        {required currentLength,
                        required isFocused,
                        maxLength}) =>
                    null,
                style: TextStyle(color: textColor, fontSize: 13),
                decoration: InputDecoration(
                  hintText:
                      TranslationService.tr(lang, 'search_ingredients_hint'),
                  hintStyle: TextStyle(color: subColor),
                  filled: true,
                  fillColor: isDark
                      ? const Color(0xFF27272A)
                      : const Color(0xFFF4F4F5),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  contentPadding: const EdgeInsets.all(10),
                ),
              ),
            ),
          if (_suggestions.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              TranslationService.tr(lang, 'search_suggestions'),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: subColor,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 260),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _suggestions.length,
                separatorBuilder: (_, __) =>
                    Divider(height: 1, color: borderColor),
                itemBuilder: (context, index) {
                  final item = _suggestions[index];
                  final name = item['name'] as String? ?? '';
                  final brand = item['brand'] as String? ?? '';
                  final barcode = item['barcode'] as String? ?? '';

                  return ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white10
                            : Colors.black.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(PhosphorIcons.barcode(),
                          size: 18, color: textColor),
                    ),
                    title: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                    ),
                    subtitle: brand.isNotEmpty
                        ? Text(
                            brand,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: subColor),
                          )
                        : null,
                    trailing: Icon(PhosphorIcons.arrowRight(),
                        size: 14, color: subColor),
                    onTap: () {
                      Navigator.of(context).pop();
                      if (barcode.isNotEmpty) {
                        widget.onSelectBarcode(barcode);
                      } else {
                        widget.onSubmitName(name, null);
                      }
                    },
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.scoreExcellent,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(
                TranslationService.tr(lang, 'analyze_btn'),
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
