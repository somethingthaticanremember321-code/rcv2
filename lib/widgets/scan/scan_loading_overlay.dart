import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../theme/app_theme.dart';

/// Full-screen cinematic AI analysis loading overlay.
/// Gives the AI scanner an intentional, high-tech experience with dynamic milestones.
class ScanLoadingOverlay extends StatefulWidget {
  final String productName;
  final String healthGoal;
  final bool isReady;
  final VoidCallback onFinished;

  const ScanLoadingOverlay({
    super.key,
    required this.productName,
    this.healthGoal = 'General Health',
    this.isReady = true,
    required this.onFinished,
  });

  @override
  State<ScanLoadingOverlay> createState() => _ScanLoadingOverlayState();
}

class _ScanLoadingOverlayState extends State<ScanLoadingOverlay> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  int _currentStep = 0;
  Timer? _stepTimer;
  bool _timerFinished = false;
  bool _hasFiredFinish = false;

  final List<String> _steps = [
    'Decoding verified product ingredients...',
    'Auditing chemical additives & ultra-processing...',
    'Analyzing metabolic response & seed oils...',
    'Personalizing score to your health goal...',
  ];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.85, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _startStepSequence();
  }

  void _startStepSequence() {
    _stepTimer = Timer.periodic(const Duration(milliseconds: 450), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_currentStep < _steps.length - 1) {
        setState(() => _currentStep++);
      } else {
        timer.cancel();
        _timerFinished = true;
        _checkAndFinish();
      }
    });
  }

  void _checkAndFinish() {
    if (_hasFiredFinish) return;
    if (_timerFinished && widget.isReady) {
      _hasFiredFinish = true;
      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted) {
          widget.onFinished();
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant ScanLoadingOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isReady && widget.isReady && _timerFinished) {
      _checkAndFinish();
    }
  }

  @override
  void dispose() {
    _stepTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          color: Colors.black.withValues(alpha: 0.88),
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Pulsing Scanner Reticle
              AnimatedBuilder(
                animation: _pulseAnimation,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _pulseAnimation.value,
                    child: Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.mintFresh.withValues(alpha: 0.15),
                        border: Border.all(
                          color: AppTheme.mintFresh,
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.mintFresh.withValues(alpha: 0.4),
                            blurRadius: 30,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(
                          PhosphorIconsBold.scan,
                          color: AppTheme.mintFresh,
                          size: 40,
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 32),

              // Product Name or Headline
              Text(
                widget.productName.isNotEmpty ? widget.productName : 'Analyzing Product...',
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 8),

              Text(
                'AI Nutrition Audit in Progress',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.white60,
                ),
              ),
              const SizedBox(height: 36),

              // Dynamic Step Milestones
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                    width: 1,
                  ),
                ),
                child: Column(
                  children: List.generate(_steps.length, (index) {
                    final isDone = index < _currentStep;
                    final isCurrent = index == _currentStep;

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Icon(
                            isDone
                                ? PhosphorIconsFill.checkCircle
                                : (isCurrent
                                    ? PhosphorIconsBold.circleNotch
                                    : PhosphorIconsRegular.circle),
                            size: 18,
                            color: isDone
                                ? AppTheme.mintFresh
                                : (isCurrent ? Colors.white : Colors.white30),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _steps[index],
                              style: GoogleFonts.outfit(
                                fontSize: 13,
                                fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                                color: isDone || isCurrent ? Colors.white : Colors.white38,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
