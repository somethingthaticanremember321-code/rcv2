import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:haptic_feedback/haptic_feedback.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../models/product_facts.dart';
import '../models/product_verdict.dart';
import '../providers/user_provider.dart';
import '../services/analytics_service.dart';
import '../services/feedback_service.dart';
import '../services/label_ocr_service.dart';
import '../services/scan_controller.dart';
import '../services/translation_service.dart';
import '../services/usage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/scan/not_found_sheet.dart';
import '../widgets/scan/out_of_scans_sheet.dart';
import '../widgets/scan/scan_label_prompt_sheet.dart';
import '../widgets/scan/scan_label_retry_sheet.dart';
import '../widgets/scan/scan_loading_overlay.dart';
import '../widgets/scan/scanner_mode_overlay.dart';
import '../widgets/scan/search_sheet.dart';
import 'label_scanner_screen.dart';
import 'paywall_screen.dart';
import 'product_sheet.dart';

/// Clean Yuka-style Scanner Screen.
class ScannerScreen extends ConsumerStatefulWidget {
  final bool initialCosmeticMode;
  final bool isStandalone;
  final bool isActive;

  const ScannerScreen({
    super.key,
    this.initialCosmeticMode = false,
    this.isStandalone = true,
    this.isActive = true,
  });

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> {
  late final MobileScannerController _cameraController =
      MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
    returnImage: false,
    autoStart: widget.isActive,
  );

  bool _torchEnabled = false;
  bool _soundEnabled = true;
  String? _lastScannedBarcode;
  DateTime? _lastScanTime;
  bool _isFlowLocked = false;
  bool _isLabelMode = false;

  bool get _isForegroundActive =>
      mounted &&
      widget.isActive &&
      (ModalRoute.of(context)?.isCurrent ?? true);

  @override
  void initState() {
    super.initState();
    AnalyticsService.logScreenView('Scanner');
    _loadSoundPreference();
  }

  @override
  void didUpdateWidget(covariant ScannerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive != oldWidget.isActive) {
      if (widget.isActive) {
        if (!_isFlowLocked &&
            ref.read(scanControllerProvider).status == ScanStatus.idle) {
          _safeStartCamera();
        }
      } else {
        _safeStopCamera();
      }
    }
  }

  Future<void> _safeStartCamera() async {
    try {
      if (!mounted) return;
      if (!_cameraController.value.isRunning &&
          !_cameraController.value.isStarting) {
        await _cameraController.start();
      }
    } catch (e) {
      debugPrint('MobileScanner safeStart error ignored: $e');
    }
  }

  Future<void> _safeStopCamera() async {
    try {
      if (_cameraController.value.isRunning) {
        await _cameraController.stop();
      }
    } catch (e) {
      debugPrint('MobileScanner safeStop error ignored: $e');
    }
  }

  void _loadSoundPreference() {
    try {
      if (Hive.isBoxOpen('settings')) {
        _soundEnabled =
            Hive.box('settings').get('scan_sound_enabled', defaultValue: true);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _cameraController.dispose();
    super.dispose();
  }

  Future<void> _toggleTorch() async {
    if (!_cameraController.value.isInitialized ||
        !_cameraController.value.isRunning) {
      return;
    }
    final next = !_torchEnabled;
    setState(() => _torchEnabled = next);
    try {
      await _cameraController.toggleTorch();
    } catch (e) {
      debugPrint('MobileScanner toggleTorch error ignored: $e');
      if (mounted) {
        setState(() => _torchEnabled = !next);
      }
    }
  }

  void _toggleSound() {
    setState(() => _soundEnabled = !_soundEnabled);
    try {
      if (Hive.isBoxOpen('settings')) {
        Hive.box('settings').put('scan_sound_enabled', _soundEnabled);
      }
    } catch (_) {}
  }

  void _onDetect(BarcodeCapture capture) {
    if (!_isForegroundActive || _isFlowLocked || _isLabelMode) return;

    final scanState = ref.read(scanControllerProvider);
    if (scanState.status != ScanStatus.idle) return;

    final barcodes = capture.barcodes;
    if (barcodes.isEmpty || barcodes.first.rawValue == null) return;

    final raw = barcodes.first.rawValue!.trim();
    if (raw.isEmpty) return;

    if (scanState.hasResult && scanState.barcode == raw) {
      return;
    }

    final now = DateTime.now();
    if (_lastScanTime != null) {
      final elapsed = now.difference(_lastScanTime!).inMilliseconds;
      if (_lastScannedBarcode == raw && elapsed < 5000) {
        return;
      }
      if (elapsed < 2000) {
        return;
      }
    }

    _lastScannedBarcode = raw;
    _lastScanTime = now;

    if (_soundEnabled) {
      Haptics.vibrate(HapticsType.light);
    }
    AnalyticsService.logScanStarted();

    ref.read(scanControllerProvider.notifier).scanBarcode(raw);
  }

  Future<void> _openFullProductScreen(
    ProductFacts facts,
    ProductVerdict verdict,
  ) async {
    if (_isFlowLocked) return;
    _isFlowLocked = true;
    await _safeStopCamera();
    if (!mounted) return;

    final notifier = ref.read(scanControllerProvider.notifier);
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProductSheet(
          facts: facts,
          verdict: verdict,
          isModal: false,
          onChangeCategory: () {
            final newCat = facts.category == ProductCategory.cosmetic
                ? ProductCategory.food
                : ProductCategory.cosmetic;
            notifier.changeCategory(newCat);
          },
        ),
      ),
    );

    if (!mounted) {
      notifier.reset();
      return;
    }
    final isPro = ref.read(userPlanProvider) != UserPlan.free;
    if (FeedbackService.shouldShowPostFirstScanPaywall(isPro: isPro)) {
      await FeedbackService.markPostFirstScanPaywallShown();
      if (mounted) {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const PaywallScreen(isOnboarding: false),
          ),
        );
      }
    } else {
      final totalScans = UsageService.getAllTimeScansCompleted();
      if (totalScans >= 2) {
        unawaited(
          FeedbackService.maybePromptNativeReview(
            totalScans: totalScans,
            latestScore: verdict.score,
          ),
        );
      }
    }
    if (!mounted) {
      notifier.reset();
      return;
    }
    _isFlowLocked = false;
    _lastScanTime = DateTime.now();
    notifier.reset();
    if (_isForegroundActive) {
      await _safeStartCamera();
    }
  }

  /// Sequential async state-machine for missing nutrition/ingredient label OCR.
  /// Stops [MobileScanner] before opening sheets or [LabelScannerScreen] so the
  /// Camera2 HAL never contends and sheets never disappear/reappear.
  Future<void> _runLabelCaptureFlow(
    ProductFacts facts,
    ProductVerdict verdict,
  ) async {
    if (_isFlowLocked) return;
    _isFlowLocked = true;
    await _safeStopCamera();
    if (!mounted) return;

    final notifier = ref.read(scanControllerProvider.notifier);
    final isCosmetic = facts.category == ProductCategory.cosmetic;

    final action = await ScanLabelPromptSheet.show(
      context: context,
      productName: facts.name,
      isCosmetic: isCosmetic,
    );
    if (!mounted) return;

    if (action == LabelPromptAction.continueEstimate) {
      _isFlowLocked = false;
      notifier.continueWithEstimate(facts, verdict);
      return;
    }

    if (action == LabelPromptAction.dismissed) {
      _isFlowLocked = false;
      _lastScanTime = DateTime.now();
      notifier.reset();
      if (_isForegroundActive) {
        await _safeStartCamera();
      }
      return;
    }

    notifier.beginLabelCapture();

    int attempt = 0;
    const maxAttempts = 3;
    bool useGallery = action == LabelPromptAction.captureGallery;

    while (attempt < maxAttempts) {
      attempt++;
      LabelOcrResult? ocrResult;

      if (!useGallery) {
        await Future.delayed(const Duration(milliseconds: 150));
        if (!mounted) return;
        ocrResult = await Navigator.of(context).push<LabelOcrResult>(
          MaterialPageRoute(
            builder: (_) => LabelScannerScreen(
              productName: facts.name,
              isCosmetic: isCosmetic,
            ),
          ),
        );
      } else {
        ocrResult = await LabelOcrService.captureAndExtract(
          source: ImageSource.gallery,
          isCosmetic: isCosmetic,
        );
      }

      if (!mounted) return;

      if (ocrResult == null) {
        _isFlowLocked = false;
        notifier.continueWithEstimate(facts, verdict);
        return;
      }

      if (ocrResult.hasCrucialDetails ||
          (attempt >= maxAttempts && ocrResult.hasData)) {
        _isFlowLocked = false;
        notifier.enrichWithLabelOCR(facts.barcode, ocrResult, facts);
        return;
      }

      final retry = await ScanLabelRetrySheet.show(
        context: context,
        productName: facts.name,
        isCosmetic: isCosmetic,
        attempt: attempt,
        maxAttempts: maxAttempts,
      );
      if (!mounted) return;

      if (retry == LabelRetryAction.retakeCamera && attempt < maxAttempts) {
        useGallery = false;
        continue;
      }
      if (retry == LabelRetryAction.pickGallery && attempt < maxAttempts) {
        useGallery = true;
        continue;
      }

      _isFlowLocked = false;
      notifier.continueWithEstimate(facts, verdict);
      return;
    }

    _isFlowLocked = false;
    notifier.continueWithEstimate(facts, verdict);
  }

  /// Launches standalone label OCR capture from Scan Label mode, stops the
  /// barcode camera first to avoid Camera2 HAL contention, and feeds any
  /// extracted text into [ScanController.manualLookup].
  Future<void> _launchStandaloneLabelScan() async {
    if (_isFlowLocked) return;
    final isPro = ref.read(userPlanProvider) != UserPlan.free;
    if (!UsageService.canScan(isPro)) {
      await _openOutOfScansSheet();
      return;
    }
    _isFlowLocked = true;
    await _safeStopCamera();
    if (!mounted) return;

    final ocrResult = await Navigator.of(context).push<LabelOcrResult>(
      MaterialPageRoute(
        builder: (_) => LabelScannerScreen(
          productName: '',
          isCosmetic: widget.initialCosmeticMode,
        ),
      ),
    );

    if (!mounted) return;
    _isFlowLocked = false;

    if (ocrResult != null && ocrResult.hasData) {
      final extractedIngredients = (ocrResult.ingredients != null &&
              ocrResult.ingredients!.trim().isNotEmpty)
          ? ocrResult.ingredients!.trim()
          : ocrResult.rawText.trim();
      ref.read(scanControllerProvider.notifier).manualLookup(
            'Scanned Label',
            category: widget.initialCosmeticMode
                ? ProductCategory.cosmetic
                : ProductCategory.food,
            ingredients:
                extractedIngredients.isNotEmpty ? extractedIngredients : null,
          );
      return;
    }

    _lastScanTime = DateTime.now();
    if (_isForegroundActive) {
      await _safeStartCamera();
    }
  }

  Future<void> _openSearchSheet() async {
    if (_isFlowLocked) return;
    _isFlowLocked = true;
    await _safeStopCamera();
    if (!mounted) return;

    final notifier = ref.read(scanControllerProvider.notifier);
    bool submitted = false;

    await SearchSheet.show(
      context: context,
      onSelectBarcode: (barcode) {
        submitted = true;
        notifier.scanBarcode(barcode);
      },
      onSubmitName: (name, ingredients) {
        submitted = true;
        notifier.manualLookup(name, ingredients: ingredients);
      },
    );

    if (!mounted) return;
    _isFlowLocked = false;
    if (!submitted &&
        ref.read(scanControllerProvider).status == ScanStatus.idle &&
        _isForegroundActive) {
      await _safeStartCamera();
    }
  }

  Future<void> _openNotFoundSheet(String barcode) async {
    if (_isFlowLocked) return;
    _isFlowLocked = true;
    await _safeStopCamera();
    if (!mounted) return;

    final notifier = ref.read(scanControllerProvider.notifier);
    final submission = await NotFoundSheet.show(
      context: context,
      barcode: barcode,
    );

    if (!mounted) {
      notifier.reset();
      return;
    }

    _isFlowLocked = false;
    if (submission != null) {
      if (submission.snapLabelRequested) {
        notifier.reset();
        await _launchStandaloneLabelScan();
        return;
      }
      notifier.manualLookup(
        submission.name,
        category: submission.category,
        ingredients: submission.ingredients,
      );
    } else {
      notifier.reset();
      if (_isForegroundActive) {
        await _safeStartCamera();
      }
    }
  }

  Future<void> _openOutOfScansSheet() async {
    if (_isFlowLocked) return;
    _isFlowLocked = true;
    await _safeStopCamera();
    if (!mounted) return;

    final notifier = ref.read(scanControllerProvider.notifier);
    final action = await OutOfScansSheet.show(context);

    if (!mounted) {
      notifier.reset();
      return;
    }

    if (action == OutOfScansAction.scanGranted) {
      _isFlowLocked = false;
      final retried = await notifier.retryPendingAfterAdGrant();
      if (!retried && mounted) {
        notifier.reset();
        if (_isForegroundActive) {
          await _safeStartCamera();
        }
      }
      return;
    }

    if (action == OutOfScansAction.openPaywall) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const PaywallScreen()),
      );
      if (!mounted) {
        notifier.reset();
        return;
      }
      _isFlowLocked = false;
      final isNowPro = ref.read(userPlanProvider) != UserPlan.free;
      if (isNowPro) {
        final retried = await notifier.retryPendingAfterAdGrant();
        if (retried) return;
      }
      notifier.reset();
      if (_isForegroundActive) {
        await _safeStartCamera();
      }
      return;
    }

    _isFlowLocked = false;
    notifier.reset();
    if (_isForegroundActive) {
      await _safeStartCamera();
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final scanState = ref.watch(scanControllerProvider);

    ref.listen<ScanState>(scanControllerProvider, (prev, next) {
      if (!_isForegroundActive || _isFlowLocked) return;

      if (next.status == ScanStatus.needsLabelScan &&
          next.facts != null &&
          next.verdict != null) {
        _runLabelCaptureFlow(next.facts!, next.verdict!);
      } else if (next.status == ScanStatus.outOfScans) {
        _openOutOfScansSheet();
      } else if (next.status == ScanStatus.notFound && next.barcode != null) {
        _openNotFoundSheet(next.barcode!);
      } else if (next.status == ScanStatus.error) {
        String msg;
        final err = next.errorMessage ?? '';
        if (next.isOffline) {
          msg = TranslationService.tr(lang, 'offline_unknown_desc');
        } else if (err == 'ai_unavailable') {
          msg = 'Service temporarily unavailable — please try again in a moment.';
        } else if (err.startsWith('rate_limit_burst:')) {
          final sec = err.split(':').last;
          msg = TranslationService.tr(lang, 'rate_limit_burst')
              .replaceAll('{sec}', sec);
        } else if (err == 'rate_limit_daily') {
          msg = TranslationService.tr(lang, 'rate_limit_daily');
        } else {
          msg = err.isNotEmpty ? err : 'An error occurred.';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppTheme.coralAction,
          ),
        );
        ref.read(scanControllerProvider.notifier).reset();
      }
    });

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Camera View
          MobileScanner(
            controller: _cameraController,
            onDetect: _onDetect,
          ),

          // 2. Center Reticle (Animated laser beam + corner brackets)
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 72),
              child: _ScannerReticle(
                width: _isLabelMode ? 290 : 260,
                height: _isLabelMode ? 230 : 170,
              ),
            ),
          ),

          // 3. Top Action Bar
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    if (widget.isStandalone && Navigator.canPop(context))
                      _buildCircleButton(
                        icon: PhosphorIcons.x(),
                        label:
                            MaterialLocalizations.of(context).closeButtonTooltip,
                        onTap: () => Navigator.of(context).pop(),
                      )
                    else
                      const SizedBox(width: 48),
                    const Spacer(),
                    _buildCircleButton(
                      icon: _torchEnabled
                          ? PhosphorIcons.flashlight(PhosphorIconsStyle.fill)
                          : PhosphorIcons.flashlight(),
                      label: 'Flash',
                      isActive: _torchEnabled,
                      onTap: _toggleTorch,
                    ),
                    const SizedBox(width: 10),
                    _buildCircleButton(
                      icon: _soundEnabled
                          ? PhosphorIcons.speakerHigh(PhosphorIconsStyle.fill)
                          : PhosphorIcons.speakerSlash(),
                      label: 'Sound',
                      isActive: _soundEnabled,
                      onTap: _toggleSound,
                    ),
                    const SizedBox(width: 10),
                    _buildCircleButton(
                      icon: PhosphorIcons.magnifyingGlass(),
                      label: TranslationService.tr(lang, 'search_hint'),
                      onTap: _openSearchSheet,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 4. Floating Mode Switcher, Label Capture CTA & Bottom Hint when idle
          if (scanState.status == ScanStatus.idle)
            ScannerModeOverlay(
              isLabelMode: _isLabelMode,
              lang: lang,
              onModeChanged: (isLabel) {
                if (_isLabelMode == isLabel) return;
                setState(() => _isLabelMode = isLabel);
              },
              onCaptureLabel: _launchStandaloneLabelScan,
            ),

          // 5. Full-screen Cinematic AI Loading Overlay
          if (_isForegroundActive &&
              !_isFlowLocked &&
              (scanState.status == ScanStatus.lookingUp ||
                  scanState.status == ScanStatus.scored ||
                  scanState.status == ScanStatus.enriched))
            ScanLoadingOverlay(
              productName: scanState.facts?.name ?? '',
              healthGoal: ref.watch(healthProfileProvider).label,
              isReady: scanState.hasResult,
              onFinished: () {
                if (mounted && scanState.hasResult && !_isFlowLocked) {
                  _openFullProductScreen(scanState.facts!, scanState.verdict!);
                }
              },
            ),
        ],
      ),
    );
  }

  Widget _buildCircleButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isActive = false,
  }) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: isActive ? Colors.white : Colors.black54,
        shape: CircleBorder(
          side: BorderSide(
            color: isActive ? Colors.white : Colors.white24,
            width: 1,
          ),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(
              icon,
              color: isActive ? Colors.black : Colors.white,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}

/// Animated reticle with sweeping laser beam
class _ScannerReticle extends StatefulWidget {
  final double width;
  final double height;

  const _ScannerReticle({
    required this.width,
    required this.height,
  });

  @override
  State<_ScannerReticle> createState() => _ScannerReticleState();
}

class _ScannerReticleState extends State<_ScannerReticle>
    with SingleTickerProviderStateMixin {
  AnimationController? _laserController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.of(context).disableAnimations;
    if (disableAnimations) {
      _laserController?.stop();
      _laserController?.dispose();
      _laserController = null;
    } else {
      _laserController ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2000),
      )..repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _laserController?.dispose();
    _laserController = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.of(context).disableAnimations;
    final controller = _laserController;

    return AnimatedContainer(
      duration:
          disableAnimations ? Duration.zero : const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: widget.width,
      height: widget.height,
      child: disableAnimations || controller == null
          ? CustomPaint(
              painter: _CornerBracketPainter(laserProgress: 0.5),
            )
          : AnimatedBuilder(
              animation: controller,
              builder: (context, child) {
                return CustomPaint(
                  painter: _CornerBracketPainter(
                    laserProgress: controller.value,
                  ),
                );
              },
            ),
    );
  }
}

/// Custom painter for 4 thin white corner brackets and sweeping laser
class _CornerBracketPainter extends CustomPainter {
  final double laserProgress;

  _CornerBracketPainter({this.laserProgress = 0.5});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const cornerLength = 24.0;
    const radius = 8.0;

    final tlPath = Path()
      ..moveTo(0, cornerLength)
      ..lineTo(0, radius)
      ..quadraticBezierTo(0, 0, radius, 0)
      ..lineTo(cornerLength, 0);
    canvas.drawPath(tlPath, paint);

    final trPath = Path()
      ..moveTo(size.width - cornerLength, 0)
      ..lineTo(size.width - radius, 0)
      ..quadraticBezierTo(size.width, 0, size.width, radius)
      ..lineTo(size.width, cornerLength);
    canvas.drawPath(trPath, paint);

    final blPath = Path()
      ..moveTo(0, size.height - cornerLength)
      ..lineTo(0, size.height - radius)
      ..quadraticBezierTo(0, size.height, radius, size.height)
      ..lineTo(cornerLength, size.height);
    canvas.drawPath(blPath, paint);

    final brPath = Path()
      ..moveTo(size.width - cornerLength, size.height)
      ..lineTo(size.width - radius, size.height)
      ..quadraticBezierTo(
          size.width, size.height, size.width, size.height - radius)
      ..lineTo(size.width, size.height - cornerLength);
    canvas.drawPath(brPath, paint);

    final laserY = (size.height - 24) * laserProgress + 12;
    final laserPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          AppTheme.mintFresh.withValues(alpha: 0.3),
          AppTheme.mintFresh,
          AppTheme.mintFresh.withValues(alpha: 0.3),
          Colors.transparent,
        ],
        stops: const [0.0, 0.15, 0.5, 0.85, 1.0],
      ).createShader(Rect.fromLTWH(8, laserY - 1, size.width - 16, 2))
      ..strokeWidth = 2.0;

    canvas.drawLine(
      Offset(12, laserY),
      Offset(size.width - 12, laserY),
      laserPaint,
    );

    final glowPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppTheme.mintFresh.withValues(alpha: 0.12),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(12, laserY - 10, size.width - 24, 10));

    canvas.drawRect(
      Rect.fromLTWH(12, laserY - 10, size.width - 24, 10),
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CornerBracketPainter oldDelegate) =>
      oldDelegate.laserProgress != laserProgress;
}
