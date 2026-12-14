import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../models/product_facts.dart';
import '../../providers/user_provider.dart';
import '../../services/offline_db_service.dart';
import '../../services/product_lookup_service.dart';
import '../../services/translation_service.dart';
import '../../theme/app_theme.dart';
import '../ui/app_sheet.dart';

/// Typed result returned when the user submits a missing product.
class NotFoundSubmission {
  final ProductCategory category;
  final String name;
  final String? ingredients;
  final bool snapLabelRequested;

  const NotFoundSubmission({
    required this.category,
    required this.name,
    this.ingredients,
    this.snapLabelRequested = false,
  });

  const NotFoundSubmission.snapLabel()
      : category = ProductCategory.food,
        name = '',
        ingredients = null,
        snapLabelRequested = true;
}

/// Not Found Sheet (12.6)
///
/// Features:
/// - Step 1: Choose category (Food / Beauty / Other)
/// - Step 2: Product name input
/// - Optional ingredients photo or text
/// - "Add and check" button
/// - Notice when "Other" is selected
class NotFoundSheet extends ConsumerStatefulWidget {
  final String barcode;

  const NotFoundSheet({
    super.key,
    required this.barcode,
  });

  static Future<NotFoundSubmission?> show({
    required BuildContext context,
    required String barcode,
  }) {
    return AppSheet.show<NotFoundSubmission>(
      context: context,
      title: null,
      child: NotFoundSheet(barcode: barcode),
    );
  }

  @override
  ConsumerState<NotFoundSheet> createState() => _NotFoundSheetState();
}

class _NotFoundSheetState extends ConsumerState<NotFoundSheet> {
  ProductCategory? _selectedCategory = ProductCategory.food;
  bool _isOther = false;
  bool _showManualForm = false;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _ingredientsController = TextEditingController();
  bool _showIngredientsField = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _ingredientsController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (!ProductLookupService.isValidProductName(name, widget.barcode)) {
      setState(() {
        _error = 'Please enter a valid product name (at least 3 characters).';
      });
      return;
    }

    final cat = _selectedCategory ?? ProductCategory.food;
    final ingredients = _ingredientsController.text.trim();

    // Save to user DB and local cache
    OfflineDBService.saveUserProduct(
      widget.barcode,
      name,
      ingredients,
    );

    Navigator.of(context).pop(
      NotFoundSubmission(
        category: cat,
        name: name,
        ingredients: ingredients.isNotEmpty ? ingredients : null,
      ),
    );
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
          // Title
          Text(
            TranslationService.tr(lang, 'not_found_title'),
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Snap a photo of the nutrition facts or ingredients list for an instant score.',
            style: TextStyle(fontSize: 13.5, color: subColor, height: 1.4),
          ),
          const SizedBox(height: 16),

          // Single 1-Tap Primary Action: Instant Label OCR
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              key: const Key('not_found_ocr_cta'),
              onPressed: () => Navigator.of(context).pop(const NotFoundSubmission.snapLabel()),
              icon: Icon(PhosphorIcons.camera(PhosphorIconsStyle.bold), size: 20),
              label: Text(
                'Snap back label (OCR)',
                style: GoogleFonts.outfit(fontSize: 15.5, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.scoreExcellent,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          const SizedBox(height: 8),

          Center(
            child: TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => setState(() => _showManualForm = !_showManualForm),
              child: Text(
                _showManualForm ? 'Hide manual entry' : 'Or type product name manually',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: subColor),
              ),
            ),
          ),

          if (_showManualForm) ...[
          const SizedBox(height: 8),

          // Step 1: Category Picker
          Text(
            TranslationService.tr(lang, 'not_found_step1'),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: subColor,
            ),
          ),
          const SizedBox(height: 10),

          _buildCategoryOption(
            category: ProductCategory.food,
            icon: PhosphorIcons.forkKnife(PhosphorIconsStyle.bold),
            title: TranslationService.tr(lang, 'cat_food'),
            subtitle: TranslationService.tr(lang, 'cat_food_sub'),
            isSelected: _selectedCategory == ProductCategory.food && !_isOther,
            onTap: () {
              setState(() {
                _selectedCategory = ProductCategory.food;
                _isOther = false;
              });
            },
          ),
          const SizedBox(height: 8),

          _buildCategoryOption(
            category: ProductCategory.cosmetic,
            icon: PhosphorIcons.sparkle(PhosphorIconsStyle.bold),
            title: TranslationService.tr(lang, 'cat_beauty'),
            subtitle: TranslationService.tr(lang, 'cat_beauty_sub'),
            isSelected: _selectedCategory == ProductCategory.cosmetic && !_isOther,
            onTap: () {
              setState(() {
                _selectedCategory = ProductCategory.cosmetic;
                _isOther = false;
              });
            },
          ),
          const SizedBox(height: 8),

          _buildCategoryOption(
            category: ProductCategory.other,
            icon: PhosphorIcons.dotsThreeOutline(PhosphorIconsStyle.bold),
            title: TranslationService.tr(lang, 'cat_other'),
            subtitle: TranslationService.tr(lang, 'cat_other_sub'),
            isSelected: _isOther,
            onTap: () {
              setState(() {
                _isOther = true;
                _selectedCategory = ProductCategory.other;
              });
            },
          ),
          const SizedBox(height: 18),

          if (_isOther) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF27272A) : const Color(0xFFF4F4F5),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(PhosphorIcons.info(), color: subColor, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      TranslationService.tr(lang, 'not_found_other_notice'),
                      style: TextStyle(fontSize: 13, color: textColor),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(TranslationService.tr(lang, 'cancel')),
              ),
            ),
          ] else if (_selectedCategory != null) ...[
            // Step 2: Name Input
            Text(
              TranslationService.tr(lang, 'not_found_step2'),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: subColor,
              ),
            ),
            const SizedBox(height: 8),

            TextField(
              controller: _nameController,
              autofocus: true,
              maxLength: 120,
              buildCounter: (_,
                      {required currentLength,
                      required isFocused,
                      maxLength}) =>
                  null,
              style: TextStyle(color: textColor, fontSize: 15, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                hintText: TranslationService.tr(lang, 'not_found_name_hint'),
                hintStyle: TextStyle(color: subColor),
                filled: true,
                fillColor: isDark ? const Color(0xFF27272A) : const Color(0xFFF4F4F5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: borderColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppTheme.scoreExcellent, width: 1.5),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppTheme.coralAction, fontSize: 12),
                ),
              ),
            const SizedBox(height: 12),

            // Optional Ingredients toggle / field
            if (!_showIngredientsField)
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => setState(() => _showIngredientsField = true),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    children: [
                      Icon(PhosphorIcons.plusCircle(), size: 16, color: AppTheme.scoreExcellent),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          TranslationService.tr(lang, 'search_add_ingredients'),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.scoreExcellent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              TextField(
                controller: _ingredientsController,
                maxLines: 3,
                maxLength: 1500,
                buildCounter: (_,
                        {required currentLength,
                        required isFocused,
                        maxLength}) =>
                    null,
                style: TextStyle(color: textColor, fontSize: 13),
                decoration: InputDecoration(
                  hintText: TranslationService.tr(lang, 'search_ingredients_hint'),
                  hintStyle: TextStyle(color: subColor),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF27272A) : const Color(0xFFF4F4F5),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  contentPadding: const EdgeInsets.all(12),
                ),
              ),
            const SizedBox(height: 20),

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.scoreExcellent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(
                  TranslationService.tr(lang, 'btn_add_and_check'),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
          ] // end _showManualForm
        ],
      ),
    );
  }

  Widget _buildCategoryOption({
    required ProductCategory category,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF18181B);
    final subColor = isDark ? const Color(0xFFA1A1AA) : const Color(0xFF52525B);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.scoreExcellent.withValues(alpha: isDark ? 0.2 : 0.1)
              : (isDark ? const Color(0xFF27272A) : const Color(0xFFF4F4F5)),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppTheme.scoreExcellent : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.scoreExcellent
                    : (isDark ? Colors.white12 : Colors.black.withValues(alpha: 0.05)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : textColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: subColor,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle_rounded,
                color: AppTheme.scoreExcellent,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}
