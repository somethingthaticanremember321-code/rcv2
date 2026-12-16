import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:yuck/screens/onboarding_screen.dart';
import 'package:yuck/screens/paywall_screen.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tempDir = await Directory.systemTemp.createTemp('yuck_onboarding_test_');
    Hive.init(tempDir.path);
    await Hive.openBox('settings');
  });

  setUp(() async {
    await Hive.box('settings').clear();
  });

  tearDownAll(() async {
    try {
      await Hive.close().timeout(const Duration(seconds: 2));
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true).timeout(const Duration(seconds: 2));
      }
    } catch (_) {}
  });

  testWidgets('OnboardingScreen switches languages live across 2 steps with 1-tap sample option and zero cold paywall', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: OnboardingScreen(),
        ),
      ),
    );

    await tester.pump();

    // Step 1 interactive product preview renders cleanly in EN
    expect(find.byKey(const Key('ob_live_demo_toggle_bad')), findsOneWidget);
    expect(find.byKey(const Key('ob_live_demo_toggle_good')), findsOneWidget);
    expect(find.text('Breakfast Cereal Bar'), findsWidgets);
    expect(find.text('Seed oils, artificial dyes & 34g sugar'), findsOneWidget);

    // 1-tap sample scan button present
    final sampleBtn = find.byKey(const Key('ob_try_sample_btn'));
    expect(sampleBtn, findsOneWidget);
    expect(tester.getSize(sampleBtn).height, greaterThanOrEqualTo(44));

    // Switch live to Spanish and verify heading translates immediately
    await tester.tap(find.text('ES'));
    await tester.pump();
    expect(find.text('Barrita de Cereal'), findsWidgets);

    // Switch back to EN
    await tester.tap(find.text('EN'));
    await tester.pump();

    // Advance Step 1 -> Step 2 (2-step funnel)
    await tester.tap(find.byKey(const Key('ob_primary_cta')));
    await tester.pumpAndSettle();

    expect(find.text('Scan your first item in 1 second'), findsOneWidget);
    expect(find.text('Start Scanning'), findsOneWidget);
    // No cold paywall pre-scan
    expect(find.byType(PaywallScreen), findsNothing);
  });
}
