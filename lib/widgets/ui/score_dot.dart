import 'package:flutter/material.dart';
import '../../models/product_verdict.dart';
import '../../theme/app_theme.dart';

class ScoreDot extends StatelessWidget {
  final Level? level;
  final Color? color;
  final double size;
  final String? semanticLabel;

  const ScoreDot({
    super.key,
    this.level,
    this.color,
    this.size = 12.0,
    this.semanticLabel,
  });

  Color _resolveColor(BuildContext context) {
    if (color != null) return color!;
    switch (level) {
      case Level.good:
        return AppTheme.scoreExcellent;
      case Level.limited:
        return AppTheme.riskLimited;
      case Level.moderate:
        return AppTheme.scorePoor;
      case Level.bad:
      default:
        return AppTheme.scoreBad;
    }
  }

  String _resolveLabel() {
    if (semanticLabel != null) return semanticLabel!;
    switch (level) {
      case Level.good:
        return 'Good';
      case Level.limited:
        return 'Limited risk';
      case Level.moderate:
        return 'Moderate risk';
      case Level.bad:
      default:
        return 'High risk';
    }
  }

  @override
  Widget build(BuildContext context) {
    final dotColor = _resolveColor(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Semantics(
      label: _resolveLabel(),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: dotColor,
          shape: BoxShape.circle,
          border: isDark && (level == Level.limited || dotColor == AppTheme.riskLimited)
              ? Border.all(color: Colors.white24, width: 1)
              : null,
        ),
      ),
    );
  }
}
