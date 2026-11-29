import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../services/translation_service.dart';
import '../../theme/app_theme.dart';

/// Floating camera-deck overlay providing the Barcode / Scan Label segmented
/// mode switcher, contextual label-capture CTA, and localized scan hint.
class ScannerModeOverlay extends StatelessWidget {
  final bool isLabelMode;
  final String lang;
  final ValueChanged<bool> onModeChanged;
  final VoidCallback onCaptureLabel;

  const ScannerModeOverlay({
    super.key,
    required this.isLabelMode,
    required this.lang,
    required this.onModeChanged,
    required this.onCaptureLabel,
  });

  @override
  Widget build(BuildContext context) {
    final barcodeLabel = TranslationService.tr(lang, 'scan_mode_barcode');
    final labelModeText = TranslationService.tr(lang, 'scan_mode_label');
    final captureText = TranslationService.tr(lang, 'label_scanner_capture');
    final hintText = TranslationService.tr(
      lang,
      isLabelMode ? 'scan_hint_label' : 'scan_hint_point',
    );

    return SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isLabelMode) ...[
                _CaptureLabelPill(
                  label: captureText,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onCaptureLabel();
                  },
                ),
                const SizedBox(height: 12),
              ],
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: Colors.white24, width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: _ModeSegmentButton(
                        key: const Key('scanner_mode_barcode'),
                        icon: PhosphorIconsBold.barcode,
                        label: barcodeLabel,
                        isSelected: !isLabelMode,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onModeChanged(false);
                        },
                      ),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: _ModeSegmentButton(
                        key: const Key('scanner_mode_label'),
                        icon: PhosphorIconsBold.textT,
                        label: labelModeText,
                        isSelected: isLabelMode,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onModeChanged(true);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  hintText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeSegmentButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModeSegmentButton({
    super.key,
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fgColor =
        isSelected ? Colors.black : Colors.white.withValues(alpha: 0.85);

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: isSelected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 96),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 18, color: fgColor),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: fgColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CaptureLabelPill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _CaptureLabelPill({
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        key: const Key('scanner_capture_label_btn'),
        color: AppTheme.mintFresh,
        borderRadius: BorderRadius.circular(26),
        elevation: 4,
        shadowColor: AppTheme.mintFresh.withValues(alpha: 0.4),
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    PhosphorIconsBold.camera,
                    color: Colors.black,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
