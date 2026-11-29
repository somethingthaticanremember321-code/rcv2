import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../services/label_ocr_service.dart';
import '../services/translation_service.dart';
import '../theme/app_theme.dart';

/// Full-screen in-app scanner for back nutrition labels & ingredient panels.
/// Guides the user with an alignment reticle, animated laser beam, and multilingual instructions.
class LabelScannerScreen extends StatefulWidget {
  final String productName;
  final bool isCosmetic;

  const LabelScannerScreen({
    super.key,
    required this.productName,
    this.isCosmetic = false,
  });

  @override
  State<LabelScannerScreen> createState() => _LabelScannerScreenState();
}

class _LabelScannerScreenState extends State<LabelScannerScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  CameraController? _controller;
  bool _isInitialized = false;
  bool _cameraInitFailed = false;
  bool _isProcessing = false;
  bool _isTorchOn = false;
  String _lang = 'en';

  late final AnimationController _laserAnim;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadLanguage();
    _initLaserAnimation();
    _initCamera();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      final ctrl = _controller;
      _controller = null;
      if (mounted) {
        setState(() {
          _isInitialized = false;
          _isTorchOn = false;
        });
      }
      ctrl?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      if (_controller == null && !_isInitialized && mounted) {
        _initCamera();
      }
    }
  }

  void _loadLanguage() {
    try {
      if (Hive.isBoxOpen('settings')) {
        _lang = Hive.box('settings').get('language', defaultValue: 'en');
      }
    } catch (_) {}
  }

  void _initLaserAnimation() {
    _laserAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
  }

  Future<void> _initCamera() async {
    if (mounted) {
      setState(() {
        _cameraInitFailed = false;
        _isInitialized = false;
      });
    }

    for (int attempt = 1; attempt <= 3; attempt++) {
      try {
        final cameras = await availableCameras();
        if (cameras.isEmpty) {
          throw StateError('No cameras available');
        }

        final backCamera = cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.back,
          orElse: () => cameras.first,
        );

        final controller = CameraController(
          backCamera,
          ResolutionPreset.high,
          enableAudio: false,
        );

        await controller.initialize();
        if (!mounted) {
          await controller.dispose();
          return;
        }

        setState(() {
          _controller = controller;
          _isInitialized = true;
          _cameraInitFailed = false;
        });
        return;
      } catch (e) {
        debugPrint(
            'LabelScannerScreen camera init error (attempt $attempt/3): $e');
        if (attempt < 3) {
          await Future.delayed(const Duration(milliseconds: 250));
          if (!mounted) return;
        }
      }
    }

    if (mounted) {
      setState(() {
        _cameraInitFailed = true;
        _isInitialized = false;
      });
    }
  }

  Future<void> _toggleTorch() async {
    if (_controller == null || !_isInitialized) return;
    try {
      final newTorch = !_isTorchOn;
      await _controller!
          .setFlashMode(newTorch ? FlashMode.torch : FlashMode.off);
      if (mounted) {
        setState(() => _isTorchOn = newTorch);
      }
    } catch (e) {
      debugPrint('Torch toggle error: $e');
    }
  }

  Future<void> _scanFromGallery() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);
    try {
      final picker = ImagePicker();
      final XFile? file = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 92,
      );
      if (file == null) {
        if (mounted) setState(() => _isProcessing = false);
        return;
      }
      await _processImagePath(file.path, deleteSourceFile: false);
    } catch (e) {
      debugPrint('Gallery picker error: $e');
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _captureAndScan() async {
    if (_controller == null || !_isInitialized || _isProcessing) return;

    setState(() => _isProcessing = true);
    await HapticFeedback.selectionClick();

    try {
      final XFile file = await _controller!.takePicture();
      await _processImagePath(file.path, deleteSourceFile: true);
    } catch (e) {
      debugPrint('Capture error: $e');
      if (mounted) {
        setState(() => _isProcessing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(TranslationService.tr(_lang, 'label_capture_error')),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _processImagePath(
    String path, {
    required bool deleteSourceFile,
  }) async {
    final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFilePath(path);
      final recognizedText = await textRecognizer.processImage(inputImage);
      final raw = recognizedText.text.trim();

      if (raw.isEmpty) {
        if (mounted) {
          setState(() => _isProcessing = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text(TranslationService.tr(_lang, 'label_no_text_detected')),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppTheme.scorePoor,
            ),
          );
        }
        return;
      }

      await HapticFeedback.heavyImpact();
      final result = LabelOcrService.parseLabelText(
        raw,
        isCosmetic: widget.isCosmetic,
      );

      if (deleteSourceFile) {
        try {
          final f = File(path);
          if (await f.exists()) await f.delete();
        } catch (_) {}
      }

      if (mounted) {
        Navigator.of(context).pop(result);
      }
    } catch (e) {
      debugPrint('OCR processing error: $e');
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    } finally {
      await textRecognizer.close();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _laserAnim.dispose();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    final boxWidth = size.width * 0.85;
    final boxHeight = boxWidth * 0.88;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Live camera feed, error panel, or loading indicator
          if (_isInitialized && _controller != null)
            Center(child: CameraPreview(_controller!))
          else if (_cameraInitFailed)
            _buildCameraErrorOverlay()
          else
            const Center(
              child: CircularProgressIndicator(color: AppTheme.mintFresh),
            ),

          if (!_cameraInitFailed) ...[
            // 2. Dark overlay mask with cutout
            CustomPaint(
              size: size,
              painter: _ScannerHoleOverlayPainter(
                cutoutRect: Rect.fromCenter(
                  center: Offset(size.width / 2, size.height * 0.44),
                  width: boxWidth,
                  height: boxHeight,
                ),
              ),
            ),

            // 3. Viewfinder Reticle & Animated Laser
            Positioned(
              left: (size.width - boxWidth) / 2,
              top: (size.height * 0.44) - (boxHeight / 2),
              width: boxWidth,
              height: boxHeight,
              child: Stack(
                children: [
                  CustomPaint(
                    size: Size(boxWidth, boxHeight),
                    painter: _CornerBracketsPainter(
                      color: AppTheme.mintFresh,
                      cornerLength: 28,
                      strokeWidth: 3.5,
                    ),
                  ),
                  AnimatedBuilder(
                    animation: _laserAnim,
                    builder: (context, child) {
                      final laserY = _laserAnim.value * (boxHeight - 4);
                      return Positioned(
                        top: laserY,
                        left: 8,
                        right: 8,
                        child: Container(
                          height: 2.5,
                          decoration: BoxDecoration(
                            color: AppTheme.mintFresh,
                            boxShadow: [
                              BoxShadow(
                                color:
                                    AppTheme.mintFresh.withValues(alpha: 0.85),
                                blurRadius: 8,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // 4. Guidance Text below viewfinder
            Positioned(
              top: (size.height * 0.44) + (boxHeight / 2) + 18,
              left: 24,
              right: 24,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.15),
                    width: 1,
                  ),
                ),
                child: Text(
                  TranslationService.tr(_lang, 'label_scanner_hint'),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
              ),
            ),
          ],

          // 5. Top Bar (Close, Torch, Title)
          Positioned(
            top: topPadding + 10,
            left: 16,
            right: 16,
            child: Row(
              children: [
                _buildCircleIconButton(
                  icon: PhosphorIconsBold.x,
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  isActive: false,
                  onTap: () => Navigator.of(context).pop(),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        TranslationService.tr(_lang, 'label_scanner_title'),
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (widget.productName.isNotEmpty)
                        Text(
                          widget.productName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                    ],
                  ),
                ),
                _buildCircleIconButton(
                  icon: _isTorchOn
                      ? PhosphorIconsFill.flashlight
                      : PhosphorIconsBold.flashlight,
                  tooltip: 'Toggle flash',
                  isActive: _isTorchOn,
                  onTap: _toggleTorch,
                ),
              ],
            ),
          ),

          // 6. Processing overlay
          if (_isProcessing)
            Container(
              color: Colors.black.withValues(alpha: 0.75),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(
                      color: AppTheme.mintFresh,
                      strokeWidth: 3,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      TranslationService.tr(_lang, 'label_scanner_analyzing'),
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 7. Bottom Shutter Bar (hidden during camera error since error panel has its own buttons)
          if (!_cameraInitFailed)
            Positioned(
              bottom: bottomPadding + 20,
              left: 24,
              right: 24,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Semantics(
                    button: true,
                    label:
                        TranslationService.tr(_lang, 'label_retake_gallery_btn'),
                    child: Material(
                      color: Colors.white.withValues(alpha: 0.15),
                      shape: CircleBorder(
                        side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.3)),
                      ),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _isProcessing ? null : _scanFromGallery,
                        child: const SizedBox(
                          width: 52,
                          height: 52,
                          child: Icon(
                            PhosphorIconsBold.image,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: TranslationService.tr(_lang, 'label_scanner_title'),
                    child: Material(
                      color: Colors.transparent,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _isProcessing ? null : _captureAndScan,
                        child: Container(
                          width: 78,
                          height: 78,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [AppTheme.mintFresh, Color(0xFF00C853)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    AppTheme.mintFresh.withValues(alpha: 0.4),
                                blurRadius: 18,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Center(
                            child: Container(
                              width: 66,
                              height: 66,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 3),
                              ),
                              child: const Icon(
                                PhosphorIconsBold.scan,
                                color: Colors.white,
                                size: 30,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 52, height: 52),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCircleIconButton({
    required IconData icon,
    required String tooltip,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: tooltip,
      child: Material(
        color: isActive
            ? AppTheme.mintFresh
            : Colors.black.withValues(alpha: 0.5),
        shape: CircleBorder(
          side: BorderSide(
            color: isActive ? AppTheme.mintFresh : Colors.white24,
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

  Widget _buildCameraErrorOverlay() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                PhosphorIconsBold.cameraSlash,
                color: Colors.white,
                size: 30,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              TranslationService.tr(_lang, 'label_camera_error'),
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _initCamera,
                icon: const Icon(PhosphorIconsBold.arrowClockwise,
                    size: 18, color: Colors.black),
                label: Text(
                  TranslationService.tr(_lang, 'retry'),
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.mintFresh,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _scanFromGallery,
                icon: const Icon(PhosphorIconsBold.image,
                    size: 18, color: Colors.white),
                label: Text(
                  TranslationService.tr(_lang, 'label_retake_gallery_btn'),
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  side: const BorderSide(color: Colors.white30),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom painter that blacks out everything outside the viewfinder rectangle
class _ScannerHoleOverlayPainter extends CustomPainter {
  final Rect cutoutRect;

  _ScannerHoleOverlayPainter({required this.cutoutRect});

  @override
  void paint(Canvas canvas, Size size) {
    final backgroundPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));

    final cutoutPath = Path()
      ..addRRect(RRect.fromRectAndRadius(cutoutRect, const Radius.circular(20)));

    final overlayPath =
        Path.combine(PathOperation.difference, backgroundPath, cutoutPath);

    final paint = Paint()..color = Colors.black.withValues(alpha: 0.6);
    canvas.drawPath(overlayPath, paint);
  }

  @override
  bool shouldRepaint(covariant _ScannerHoleOverlayPainter oldDelegate) {
    return oldDelegate.cutoutRect != cutoutRect;
  }
}

/// Custom painter for glowing corner brackets
class _CornerBracketsPainter extends CustomPainter {
  final Color color;
  final double cornerLength;
  final double strokeWidth;

  _CornerBracketsPainter({
    required this.color,
    required this.cornerLength,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    const r = 20.0;
    final w = size.width;
    final h = size.height;

    canvas.drawPath(
      Path()
        ..moveTo(0, cornerLength)
        ..lineTo(0, r)
        ..quadraticBezierTo(0, 0, r, 0)
        ..lineTo(cornerLength, 0),
      paint,
    );

    canvas.drawPath(
      Path()
        ..moveTo(w - cornerLength, 0)
        ..lineTo(w - r, 0)
        ..quadraticBezierTo(w, 0, w, r)
        ..lineTo(w, cornerLength),
      paint,
    );

    canvas.drawPath(
      Path()
        ..moveTo(0, h - cornerLength)
        ..lineTo(0, h - r)
        ..quadraticBezierTo(0, h, r, h)
        ..lineTo(cornerLength, h),
      paint,
    );

    canvas.drawPath(
      Path()
        ..moveTo(w - cornerLength, h)
        ..lineTo(w - r, h)
        ..quadraticBezierTo(w, h, w, h - r)
        ..lineTo(w, h - cornerLength),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CornerBracketsPainter oldDelegate) => false;
}
