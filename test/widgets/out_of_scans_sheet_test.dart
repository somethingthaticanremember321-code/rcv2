import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:yuck/providers/user_provider.dart';
import 'package:yuck/services/ads_service.dart';
import 'package:yuck/services/quota_secure_store.dart';
import 'package:yuck/services/usage_service.dart';
import 'package:yuck/widgets/scan/out_of_scans_sheet.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('yuck_oos_sheet_');
    Hive.init(tempDir.path);
    UsageService.setSecureStoreForTest(InMemoryQuotaSecureStore());
    await UsageService.resetForTest();
    await UsageService.init();
    for (int i = 1; i <= 3; i++) {
      await UsageService.incrementScanCount(barcode: 'free_$i');
    }
  });

  tearDown(() async {
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  void usePhoneViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  testWidgets(
      'hard-paywall state hides ad meter pills and Watch Ad button completely',
      (tester) async {
    usePhoneViewport(tester);
    final adState = ValueNotifier<AdLoadState>(AdLoadState.ready);
    OutOfScansAction? result;

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await showModalBottomSheet<OutOfScansAction>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => Padding(
                      padding: const EdgeInsets.all(20),
                      child: OutOfScansSheet(
                        adStateListenable: adState,
                        adsSupportedOverride: true,
                        canWatchAdOverride: false,
                        adsWatchedOverride: 0,
                      ),
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byKey(const Key('ad_meter_pill_0')), findsNothing);
    expect(find.byKey(const Key('out_of_scans_watch_ad_btn')), findsNothing);
    expect(find.byKey(const Key('out_of_scans_retry_ad_btn')), findsNothing);

    final proFinder = find.byKey(const Key('out_of_scans_get_pro_btn'));
    expect(proFinder, findsOneWidget);
    expect(tester.getSize(proFinder).height, greaterThanOrEqualTo(48));
    await tester.ensureVisible(proFinder);
    await tester.tap(proFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(result, OutOfScansAction.openPaywall);
  });

  testWidgets(
      'ad-free hard paywall shows 3-scan copy and Start Free Trial button (>=48dp)',
      (tester) async {
    usePhoneViewport(tester);
    OutOfScansAction? result;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          languageProvider.overrideWith((ref) => 'en'),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await showModalBottomSheet<OutOfScansAction>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => const Padding(
                      padding: EdgeInsets.all(20),
                      child: OutOfScansSheet(
                        canWatchAdOverride: false,
                        adsWatchedOverride: 0,
                        adsSupportedOverride: false,
                      ),
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byKey(const Key('ad_meter_pill_0')), findsNothing);
    expect(find.byKey(const Key('out_of_scans_watch_ad_btn')), findsNothing);
    expect(find.byKey(const Key('out_of_scans_retry_ad_btn')), findsNothing);
    expect(find.textContaining('ad scans used'), findsNothing);

    expect(find.text('Starter Scans Complete'), findsOneWidget);
    expect(
      find.text(
        'You used your 3 ad-free starter scans. Unlock unlimited barcode & AI label checks with Yuck Pro.',
      ),
      findsOneWidget,
    );
    expect(find.text('Start Free Trial'), findsOneWidget);

    final proFinder = find.byKey(const Key('out_of_scans_get_pro_btn'));
    expect(proFinder, findsOneWidget);
    expect(tester.getSize(proFinder).height, greaterThanOrEqualTo(48));
    await tester.ensureVisible(proFinder);
    await tester.tap(proFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(result, OutOfScansAction.openPaywall);
  });

  testWidgets('ad-free mode renders Arabic RTL copy cleanly without ad widgets',
      (tester) async {
    usePhoneViewport(tester);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          languageProvider.overrideWith((ref) => 'ar'),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: Padding(
                padding: EdgeInsets.all(20),
                child: OutOfScansSheet(
                  adsSupportedOverride: false,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byKey(const Key('ad_meter_pill_0')), findsNothing);
    expect(find.byKey(const Key('out_of_scans_watch_ad_btn')), findsNothing);
    expect(find.text('اكتملت عمليات المسح المجانية'), findsOneWidget);
    expect(find.text('ابدأ التجربة المجانية'), findsOneWidget);
  });
}
