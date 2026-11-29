import re

with open('lib/theme/app_theme.dart', 'r', encoding='utf-8') as f:
    text = f.read()

# Replace lightTheme
light_theme_new = '''static ThemeData lightTheme(Color accent) {
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF4F0EB),
      primaryColor: accent,
      fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
      colorScheme: ColorScheme.light(
        primary: accent,
        secondary: const Color(0xFF1C1C1E),
        surface: const Color(0xFFFFFFFF),
        background: const Color(0xFFF4F0EB),
      ),
      iconTheme: const IconThemeData(color: Color(0xFF1C1C1E)),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: Color(0xFF1C1C1E)),
        titleTextStyle: GoogleFonts.plusJakartaSans(
          color: const Color(0xFF1E1E1E),
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      textTheme: GoogleFonts.plusJakartaSansTextTheme(ThemeData.light().textTheme).copyWith(
        displayLarge: GoogleFonts.plusJakartaSans(color: const Color(0xFF1E1E1E), fontWeight: FontWeight.w800, letterSpacing: -1),
        bodyLarge: GoogleFonts.plusJakartaSans(color: const Color(0xFF1E1E1E), fontWeight: FontWeight.w500),
        bodyMedium: GoogleFonts.plusJakartaSans(color: const Color(0xFF1E1E1E).withValues(alpha: 0.8)),
      ),
    );
  }'''
text = re.sub(r'static ThemeData lightTheme\(Color accent\) \{.*?\}\n  }', light_theme_new, text, flags=re.DOTALL)

# Replace darkTheme
dark_theme_new = '''static ThemeData darkTheme(Color accent) {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF101010),
      primaryColor: accent,
      fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
      colorScheme: ColorScheme.dark(
        primary: accent,
        secondary: const Color(0xFFFF7A45),
        surface: const Color(0xFF222222),
      ),
      iconTheme: const IconThemeData(color: Colors.white),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: GoogleFonts.plusJakartaSans(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      textTheme: GoogleFonts.plusJakartaSansTextTheme(ThemeData.dark().textTheme).copyWith(
        displayLarge: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: -1),
        bodyLarge: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.w500),
        bodyMedium: GoogleFonts.plusJakartaSans(color: Colors.white70),
      ),
    );
  }'''
text = re.sub(r'static ThemeData darkTheme\(Color accent\) \{.*?\}\n  }', dark_theme_new, text, flags=re.DOTALL)

with open('lib/theme/app_theme.dart', 'w', encoding='utf-8') as f:
    f.write(text)
print('Updated themes')
