import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../theme/app_theme.dart';

/// Standard Yuck/Yuka bottom sheet container:
/// - 20 px top radius
/// - 36x4 px drag handle
/// - Calm neutral background without gradients or heavy shadows
/// - Optional title bar with close icon
class AppSheet extends StatelessWidget {
  final String? title;
  final Widget child;
  final Widget? trailing;
  final bool showCloseButton;
  final EdgeInsetsGeometry padding;

  const AppSheet({
    super.key,
    this.title,
    required this.child,
    this.trailing,
    this.showCloseButton = true,
    this.padding = const EdgeInsets.fromLTRB(16, 0, 16, 24),
  });

  /// Static helper to display this sheet as a modal bottom sheet.
  static Future<T?> show<T>({
    required BuildContext context,
    required Widget child,
    String? title,
    Widget? trailing,
    bool showCloseButton = true,
    bool isScrollControlled = true,
    bool isDismissible = true,
    bool enableDrag = true,
  }) {
    final bgColor = AppTheme.getBackgroundColor(context);

    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: isScrollControlled,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      backgroundColor: bgColor,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => AppSheet(
        title: title,
        trailing: trailing,
        showCloseButton: showCloseButton,
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = AppTheme.getBackgroundColor(context);
    final textPrimary = AppTheme.getTextPrimary(context);
    final dividerColor = AppTheme.getDividerColor(context);

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Drag Handle
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 8),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: dividerColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Optional Header Row
            if (title != null || showCloseButton || trailing != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    if (title != null)
                      Expanded(
                        child: Text(
                          title!,
                          style: GoogleFonts.outfit(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                      )
                    else
                      const Spacer(),
                    if (trailing != null) trailing!,
                    if (showCloseButton) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        icon: Icon(PhosphorIcons.x(), size: 20, color: textPrimary),
                        onPressed: () => Navigator.of(context).pop(),
                        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                        splashRadius: 24,
                        tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                      ),
                    ],
                  ],
                ),
              ),

            // Content Child
            Flexible(
              child: Padding(
                padding: padding,
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
