import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:yuck/services/quota_secure_store.dart';
import 'package:yuck/services/reviewer_access_service.dart';
import 'package:yuck/services/usage_service.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('yuck_reviewer_test_');
    Hive.init(tempDir.path);
    await Hive.openBox('settings');
    UsageService.setSecureStoreForTest(InMemoryQuotaSecureStore());
    await UsageService.resetForTest();
    await UsageService.init();
  });

  tearDown(() async {
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('ReviewerAccessService access-code unlock', () {
    test('rejects invalid codes without activating Pro', () async {
      expect(await ReviewerAccessService.tryUnlock(''), isFalse);
      expect(await ReviewerAccessService.tryUnlock('WRONG-CODE-123'), isFalse);
      expect(ReviewerAccessService.isReviewerAccessActive(), isFalse);
      expect(Hive.box('settings').get('userPlan'), isNull);
    });

    test('unlocks Pro permanently for valid reviewer code (case & whitespace tolerant)',
        () async {
      expect(
        await ReviewerAccessService.tryUnlock('  yuck-rev-2684  '),
        isTrue,
      );
      expect(ReviewerAccessService.isReviewerAccessActive(), isTrue);
      expect(Hive.box('settings').get('userPlan'), 'yearly');
      expect(UsageService.canScan(true, barcode: 'any_barcode'), isTrue);
      expect(UsageService.getRemainingScans(true), 999);
    });
  });
}
