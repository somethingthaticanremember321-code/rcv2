import 'package:hive_flutter/hive_flutter.dart';

/// Persists Play/App Review access-code unlocks locally and protects the
/// reviewer's unlocked Pro state from being overwritten by empty store syncs.
class ReviewerAccessService {
  static const String _reviewerKey = 'reviewerAccessActive';
  static const List<int> _maskedTarget = [
    0x03,
    0xF6,
    0xAF,
    0x7E,
    0x53,
    0x95,
    0x55,
    0x0F,
    0x8F,
    0xD9,
    0x02,
    0x45,
    0xF2,
  ];

  static bool isReviewerAccessActive() {
    if (!Hive.isBoxOpen('settings')) return false;
    return Hive.box('settings').get(_reviewerKey, defaultValue: false) == true;
  }

  static bool matchesAccessCode(String rawCode) {
    final normalized = rawCode.trim().toUpperCase();
    final units = normalized.codeUnits;
    if (units.length != _maskedTarget.length) return false;
    var diff = 0;
    for (var i = 0; i < _maskedTarget.length; i++) {
      final masked = units[i] ^ ((i * 73 + 0x5A) & 0xFF);
      diff |= masked ^ _maskedTarget[i];
    }
    return diff == 0;
  }

  static Future<bool> tryUnlock(String rawCode) async {
    if (!matchesAccessCode(rawCode)) return false;
    final box = Hive.isBoxOpen('settings')
        ? Hive.box('settings')
        : await Hive.openBox('settings');
    await box.put(_reviewerKey, true);
    await box.put('userPlan', 'yearly');
    return true;
  }

  static Future<void> clearForTest() async {
    if (!Hive.isBoxOpen('settings')) return;
    final box = Hive.box('settings');
    await box.delete(_reviewerKey);
    await box.delete('userPlan');
  }
}
