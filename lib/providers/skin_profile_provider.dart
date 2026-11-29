import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// SkinProfile — separate from HealthProfile so it doesn't break existing storage.
/// Used to personalise cosmetic product analysis.
enum SkinProfile {
  normal('Normal', Icons.face_rounded,
      'Balanced skin — neither too oily nor too dry'),
  oily('Oily', Icons.water_drop_rounded,
      'Excess sebum — prone to enlarged pores and shine'),
  dry('Dry', Icons.dry_rounded,
      'Lacks moisture — prone to flaking and tightness'),
  sensitive('Sensitive', Icons.health_and_safety_rounded,
      'Easily irritated — reacts to fragrances and harsh actives'),
  combination('Combination', Icons.tune_rounded,
      'Oily T-zone, dry cheeks — needs balanced formulas');

  final String label;
  final IconData icon;
  final String description;
  const SkinProfile(this.label, this.icon, this.description);
}

final skinProfileProvider = StateProvider<SkinProfile>((ref) {
  final box = Hive.box('settings');
  final saved = box.get('skinProfile', defaultValue: 'normal') as String;
  return SkinProfile.values.firstWhere(
    (e) => e.name == saved,
    orElse: () => SkinProfile.normal,
  );
});
