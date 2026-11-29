import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import '../../services/translation_service.dart';
import 'score_dot.dart';

enum ScoreBadgeSize { small, large }

class ScoreBadge extends StatefulWidget {
  final int score;
  final String? verdictWord;
  final ScoreBadgeSize size;
  final String? lang;
  final bool animate;

  const ScoreBadge({
    super.key,
    required this.score,
    this.verdictWord,
    this.size = ScoreBadgeSize.large,
    this.lang,
    this.animate = false,
  });

  @override
  State<ScoreBadge> createState() => _ScoreBadgeState();
}

class _ScoreBadgeState extends State<ScoreBadge> with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _countAnimation;
  Animation<double>? _scaleAnimation;

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 650),
      );
      _countAnimation = CurvedAnimation(
        parent: _controller!,
        curve: Curves.easeOutCubic,
      );
      _scaleAnimation = Tween<double>(begin: 0.88, end: 1.0).animate(
        CurvedAnimation(parent: _controller!, curve: Curves.easeOutBack),
      );
      _controller!.forward();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final clampedScore = widget.score.clamp(0, 100);
    final dotColor = AppTheme.colorForScore(clampedScore);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveLang = widget.lang ?? 'en';

    final textVerdict = widget.verdictWord ??
        TranslationService.tr(
          effectiveLang,
          AppTheme.verdictKeyForScore(clampedScore),
        );

    final isLarge = widget.size == ScoreBadgeSize.large;
    final dotSize = isLarge ? 12.0 : 8.0;
    final scoreFontSize = isLarge ? 18.0 : 13.0;
    final verdictFontSize = isLarge ? 14.0 : 12.0;

    Widget badgeContent(int currentScore) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ScoreDot(color: dotColor, size: dotSize),
          SizedBox(width: isLarge ? 8 : 6),
          // Guaranteed Left-To-Right for numbers so "18/100" never renders as "100/18" in Arabic
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              '$currentScore/100',
              style: GoogleFonts.outfit(
                fontSize: scoreFontSize,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : AppTheme.lightTextPrimary,
                letterSpacing: -0.2,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            textVerdict,
            style: GoogleFonts.outfit(
              fontSize: verdictFontSize,
              fontWeight: FontWeight.w600,
              color: AppTheme.scoreTextColorFor(clampedScore, isDark),
            ),
          ),
        ],
      );
    }

    Widget content;
    if (widget.animate && _controller != null) {
      content = AnimatedBuilder(
        animation: _controller!,
        builder: (context, child) {
          final animatedScore = (_countAnimation!.value * clampedScore).round();
          return ScaleTransition(
            scale: _scaleAnimation!,
            alignment: Alignment.centerLeft,
            child: badgeContent(animatedScore),
          );
        },
      );
    } else {
      content = badgeContent(clampedScore);
    }

    return Semantics(
      label: 'Score: $clampedScore out of 100, $textVerdict',
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: content,
      ),
    );
  }
}
