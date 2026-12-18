import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../services/reviewer_access_service.dart';

enum UserPlan { free, pro, yearly }

final userPlanProvider = StateProvider<UserPlan>((ref) {
  const bool forcePro = bool.fromEnvironment('FORCE_PRO', defaultValue: false);
  if (kDebugMode && forcePro) return UserPlan.pro;
  if (ReviewerAccessService.isReviewerAccessActive()) return UserPlan.yearly;
  if (!Hive.isBoxOpen('settings')) return UserPlan.free;

  final box = Hive.box('settings');
  final saved = box.get('userPlan', defaultValue: 'free');

  if (saved == 'yearly') return UserPlan.yearly;
  if (saved == 'pro') return UserPlan.pro;
  return UserPlan.free;
});

enum HealthProfile {
  wellness('General Wellness', Icons.favorite, 'Balanced lifestyle'),
  weight('Weight Loss', Icons.monitor_weight, 'Lose body fat'),
  diabetes('Diabetes', Icons.bloodtype, 'Manage blood sugar'),
  physicality('Muscle Gain', Icons.fitness_center, 'Build strength');

  final String label;
  final IconData icon;
  final String description;
  const HealthProfile(this.label, this.icon, this.description);
}

final healthProfileProvider = StateProvider<HealthProfile>((ref) {
  if (!Hive.isBoxOpen('settings')) return HealthProfile.wellness;
  final box = Hive.box('settings');
  final saved = box.get('healthProfile', defaultValue: 'wellness') as String;
  return HealthProfile.values.firstWhere(
    (e) => e.name == saved,
    orElse: () => HealthProfile.wellness,
  );
});


final blacklistProvider = StateProvider<String>((ref) {
  if (!Hive.isBoxOpen('settings')) return '';
  final box = Hive.box('settings');
  return box.get('blacklist', defaultValue: '') as String;
});

final userGoalProvider = StateProvider<String>((ref) {
  if (!Hive.isBoxOpen('settings')) return 'General Wellness';
  final box = Hive.box('settings');
  return box.get('userGoal', defaultValue: 'General Wellness') as String;
});

final userDietProvider = StateProvider<String>((ref) {
  if (!Hive.isBoxOpen('settings')) return 'None';
  final box = Hive.box('settings');
  return box.get('userDiet', defaultValue: 'None') as String;
});

final languageProvider = StateProvider<String>((ref) {
  if (!Hive.isBoxOpen('settings')) return 'en';
  final box = Hive.box('settings');
  return box.get('language', defaultValue: 'en') as String;
});

final aiPersonalityProvider = StateProvider<String>((ref) {
  if (!Hive.isBoxOpen('settings')) return 'Professional';
  final box = Hive.box('settings');
  return box.get('aiPersonality', defaultValue: 'Professional') as String;
});
