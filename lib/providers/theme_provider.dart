import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

// -- Theme Mode --
final themeModeProvider = StateProvider<ThemeMode>((ref) {
  if (!Hive.isBoxOpen('settings')) return ThemeMode.light;
  final box = Hive.box('settings');
  final saved = box.get('themeMode', defaultValue: 'light');
  switch (saved) {
    case 'light':
      return ThemeMode.light;
    case 'system':
      return ThemeMode.system;
    default:
      return ThemeMode.dark;
  }
});

// -- Accent Color --
enum AccentTheme {
  green(Color(0xFF22C55E), 'Vital Green'),
  mint(Color(0xFF10B981), 'Clean Mint'),
  sage(Color(0xFF40916C), 'Botanical Sage'),
  teal(Color(0xFF00BFA5), 'Teal'),
  indigo(Color(0xFF4F46E5), 'Indigo');

  final Color color;
  final String label;

  const AccentTheme(this.color, this.label);
}

final accentThemeProvider = StateProvider<AccentTheme>((ref) {
  if (!Hive.isBoxOpen('settings')) return AccentTheme.green;
  final box = Hive.box('settings');
  final saved = box.get('accentTheme', defaultValue: 'green').toString();
  return AccentTheme.values.firstWhere(
    (e) =>
        e.name.toLowerCase() == saved.toLowerCase() ||
        e.label.toLowerCase() == saved.toLowerCase(),
    orElse: () => AccentTheme.green,
  );
});
