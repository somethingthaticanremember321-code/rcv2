import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yuck/constants/app_info.dart';
import 'package:yuck/services/rate_limiter.dart';

void main() {
  group('ClientRateLimiter', () {
    test('enforces per-request cooldown cleanly', () {
      var now = DateTime(2026, 11, 28, 12, 0, 0);
      final limiter = ClientRateLimiter(
        cooldown: const Duration(seconds: 3),
        maxPerWindow: 10,
        window: const Duration(minutes: 1),
        clock: () => now,
      );

      expect(limiter.tryAcquire(), isTrue);
      expect(limiter.tryAcquire(), isFalse);
      expect(limiter.remainingWait().inSeconds, 3);

      now = now.add(const Duration(seconds: 2));
      expect(limiter.tryAcquire(), isFalse);
      expect(limiter.remainingWait().inSeconds, 1);

      now = now.add(const Duration(seconds: 1));
      expect(limiter.remainingWait(), Duration.zero);
      expect(limiter.tryAcquire(), isTrue);
    });

    test('enforces sliding window maximum and prunes old entries', () {
      var now = DateTime(2026, 11, 28, 12, 0, 0);
      final limiter = ClientRateLimiter(
        cooldown: Duration.zero,
        maxPerWindow: 3,
        window: const Duration(seconds: 30),
        clock: () => now,
      );

      expect(limiter.tryAcquire(), isTrue);
      now = now.add(const Duration(seconds: 5));
      expect(limiter.tryAcquire(), isTrue);
      now = now.add(const Duration(seconds: 5));
      expect(limiter.tryAcquire(), isTrue);

      // 4th call within 30s window is blocked.
      expect(limiter.tryAcquire(), isFalse);
      expect(limiter.remainingWait(), const Duration(seconds: 20));

      // Advance past first entry expiry (30s total from t=0 -> 20s more from t=10).
      now = now.add(const Duration(seconds: 20));
      expect(limiter.remainingWait(), Duration.zero);
      expect(limiter.tryAcquire(), isTrue);

      limiter.reset();
      expect(limiter.remainingWait(), Duration.zero);
    });
  });

  group('AppInfo version sync', () {
    test('AppInfo.version matches pubspec.yaml version', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final match = RegExp(
        r'^version:\s*(\S+)',
        multiLine: true,
      ).firstMatch(pubspec);
      expect(match, isNotNull);
      expect(AppInfo.version, equals(match!.group(1)));
    });
  });
}
