import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/product_verdict.dart';
import '../services/translation_service.dart';

class AppTheme {
  // ── YUKA-STYLE TRAFFIC-LIGHT SCORING PALETTE ──
  static const Color scoreExcellent = Color(0xFF1E9E5A); // 75–100 (Deep Emerald)
  static const Color scoreGood = Color(0xFF7CB342); // 50–74 (Lime Green)
  static const Color scorePoor = Color(0xFFF08C2E); // 25–49 (Warm Orange)
  static const Color scoreBad = Color(0xFFE5483B); // 0–24 (Vibrant Coral Red)
  static const Color riskLimited = Color(0xFFF2C230); // Low-risk additive / mild warning (Amber Yellow)

  // ── YUKA-STYLE NEUTRALS ──
  static const Color lightBg = Color(0xFFFFFFFF);
  static const Color lightSurfaceGroup = Color(0xFFF5F5F7);
  static const Color lightDivider = Color(0xFFE6E6EA);
  static const Color lightTextPrimary = Color(0xFF111114);
  static const Color lightTextSecondary = Color(0xFF6B6B73);
  static const Color lightTextTertiary = Color(0xFF9A9AA2);

  static const Color darkBg = Color(0xFF121214);
  static const Color darkSurfaceGroup = Color(0xFF1B1B1F);
  static const Color darkDivider = Color(0xFF2A2A2F);
  static const Color darkTextPrimary = Color(0xFFF4F4F5);
  static const Color darkTextSecondary = Color(0xFFA1A1AA);
  static const Color darkTextTertiary = Color(0xFF71717A);

  // ── GREEN & OFF-WHITE & DARK GREY PALETTE (LEGACY COMPAT) ──
  static const Color primaryGreen = Color(0xFF22C55E); // Crisp Light Green
  static const Color lightGreenAccent = Color(0xFF34D399); // Luminous Mint Green
  static const Color mintFresh = Color(0xFF34D399);
  static const Color scoreExcellentTextLight = Color(0xFF117A43); // >= 4.5:1 AA on white
  static const Color scoreGoodTextLight = Color(0xFF3F6B13); // >= 4.5:1 AA on white
  static const Color scorePoorTextLight = Color(0xFFB45309); // >= 4.5:1 AA on white
  static const Color scoreBadTextLight = Color(0xFFB91C1C); // >= 4.5:1 AA on white
  static const Color darkGreenAccent = Color(0xFF16A34A);
  static const Color softGreenBadge = Color(0xFFDCFCE7); // Very light green for chips

  static TextStyle editorialDisplayStyle(
    BuildContext context, {
    double fontSize = 26,
    FontWeight fontWeight = FontWeight.w800,
    Color? color,
    double height = 1.15,
  }) {
    return GoogleFonts.outfit(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? getTextPrimary(context),
      height: height,
      letterSpacing: -0.6,
    );
  }

  static Color contrastTextOn(Color background) {
    return ThemeData.estimateBrightnessForColor(background) == Brightness.dark
        ? Colors.white
        : const Color(0xFF111114);
  }

  // Light Mode: Off-white Feel
  static const Color offWhiteBackground = Color(0xFFF7F5F0);
  static const Color lightBackground = Color(0xFFF7F5F0);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightText = Color(0xFF18181B);

  // Dark Mode: Dark Grey Feel (Never pure black #000)
  static const Color darkGreyBackground = Color(0xFF18181B);
  static const Color pixelBlack = Color(0xFF18181B);
  static const Color surfaceDark = Color(0xFF242428);
  static const Color cardDark = Color(0xFF27272A);
  static const Color coralAction = Color(0xFFEF4444); // Error / Red flags

  static const double blurSigma = 20.0;

  static ThemeData lightTheme(Color accent) {
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: offWhiteBackground,
      primaryColor: accent,
      fontFamily: GoogleFonts.outfit().fontFamily,
      colorScheme: ColorScheme.light(
        primary: accent,
        secondary: const Color(0xFF18181B),
        surface: lightSurface,
      ),
      iconTheme: const IconThemeData(color: Color(0xFF18181B)),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: Color(0xFF18181B)),
        titleTextStyle: GoogleFonts.outfit(
          color: const Color(0xFF18181B),
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
      textTheme: GoogleFonts.outfitTextTheme(ThemeData.light().textTheme).copyWith(
        displayLarge: GoogleFonts.outfit(color: const Color(0xFF18181B), fontWeight: FontWeight.w800, letterSpacing: -1),
        bodyLarge: GoogleFonts.outfit(color: const Color(0xFF18181B), fontWeight: FontWeight.w500),
        bodyMedium: GoogleFonts.outfit(color: const Color(0xFF18181B).withValues(alpha: 0.8)),
      ),
    );
  }

  static ThemeData darkTheme(Color accent) {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkGreyBackground,
      primaryColor: accent,
      fontFamily: GoogleFonts.outfit().fontFamily,
      colorScheme: ColorScheme.dark(
        primary: accent,
        secondary: primaryGreen,
        surface: cardDark,
      ),
      iconTheme: const IconThemeData(color: Colors.white),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: GoogleFonts.outfit(
          color: Colors.white,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
      textTheme: GoogleFonts.outfitTextTheme(ThemeData.dark().textTheme).copyWith(
        displayLarge: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: -1),
        bodyLarge: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w500),
        bodyMedium: GoogleFonts.outfit(color: Colors.white70),
      ),
    );
  }

  static Color getBackgroundColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkGreyBackground
        : offWhiteBackground;
  }

  static Color scoreColor(double score, Color defaultAccent) {
    if (score >= 8.0) return primaryGreen;
    if (score >= 5.0) return const Color(0xFFF59E0B); // Amber
    return coralAction; // Red
  }

  // ── Yuka-Style Color & Verdict Helpers ──
  static Color colorForScore(int score) {
    if (score >= 75) return scoreExcellent;
    if (score >= 50) return scoreGood;
    if (score >= 25) return scorePoor;
    return scoreBad;
  }

  /// Contrast-safe score label color on light or dark card surfaces.
  static Color scoreTextColorFor(int score, bool isDark) {
    if (isDark) return colorForScore(score);
    if (score >= 75) return scoreExcellentTextLight;
    if (score >= 50) return scoreGoodTextLight;
    if (score >= 25) return scorePoorTextLight;
    return scoreBadTextLight;
  }

  static String verdictKeyForScore(int score) {
    if (score >= 75) return 'verdict_excellent';
    if (score >= 50) return 'verdict_good';
    if (score >= 25) return 'verdict_poor';
    return 'verdict_bad';
  }

  static String verdictFor(int score, [String? lang]) {
    final key = verdictKeyForScore(score);
    if (lang != null) {
      return TranslationService.tr(lang, key);
    }
    if (score >= 75) return 'Excellent';
    if (score >= 50) return 'Good';
    if (score >= 25) return 'Poor';
    return 'Bad';
  }

  static Color colorForVerdict(Verdict verdict) {
    switch (verdict) {
      case Verdict.excellent:
        return scoreExcellent;
      case Verdict.good:
        return scoreGood;
      case Verdict.poor:
        return scorePoor;
      case Verdict.bad:
        return scoreBad;
    }
  }

  static Color colorForLevel(Level level) {
    switch (level) {
      case Level.good:
        return scoreExcellent;
      case Level.limited:
        return riskLimited;
      case Level.moderate:
        return scorePoor;
      case Level.bad:
        return scoreBad;
    }
  }

  static Color getSurfaceColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkSurfaceGroup
        : lightSurfaceGroup;
  }

  static Color getDividerColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkDivider
        : lightDivider;
  }

  static Color getTextPrimary(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkTextPrimary
        : lightTextPrimary;
  }

  static Color getTextSecondary(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkTextSecondary
        : lightTextSecondary;
  }

  static BoxDecoration glassDecoration(BuildContext context, {Color? borderColor}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      color: isDark
          ? const Color(0xFF27272A).withValues(alpha: 0.85)
          : Colors.white.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(20.0),
      border: Border.all(
        color: borderColor ??
            (isDark
                ? Colors.white.withValues(alpha: 0.08)
                : const Color(0xFFE4E1D8)),
        width: 1.5,
      ),
    );
  }

  static BoxDecoration statCardDecoration(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      color: isDark ? const Color(0xFF27272A) : const Color(0xFFFFFFFF),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: isDark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFEBE7DE),
        width: 1.5,
      ),
      boxShadow: isDark
          ? []
          : [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
    );
  }

  static Color riskColor(String risk) {
    final text = risk.toLowerCase();
    if (text.contains('high')) return coralAction;
    if (text.contains('moderate')) return const Color(0xFFF59E0B);
    if (text.contains('safe') || text.contains('low')) return primaryGreen;
    return Colors.grey;
  }

  static Color novaColor(int nova) {
    switch (nova) {
      case 1:
        return primaryGreen;
      case 2:
        return const Color(0xFF84CC16); // Lime
      case 3:
        return const Color(0xFFF59E0B); // Amber
      case 4:
        return coralAction;
      default:
        return Colors.grey;
    }
  }
}
