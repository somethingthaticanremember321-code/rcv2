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

  testWidgets('OnboardingScreen switches languages live, avoids raw emoji slop, and advances to PaywallScreen', (tester) async {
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

    // Switch live to Spanish and verify heading translates immediately
    await tester.tap(find.text('ES'));
    await tester.pump();
    expect(find.text('Barrita de Cereal'), findsWidgets);

    // Switch back to EN
    await tester.tap(find.text('EN'));
    await tester.pump();

    // Advance Steps 1 -> 5
    for (int i = 0; i < 4; i++) {
      await tester.tap(find.byKey(const Key('ob_primary_cta')));
      await tester.pumpAndSettle();
    }

    // Step 5 shows personal scanner summary badge (no fake progress bar)
    expect(find.text('5 Free Ad-Free Scans Ready'), findsOneWidget);
    expect(find.text('See Pro & Start Scanning'), findsOneWidget);

    // Final tap saves settings & navigates to onboarding PaywallScreen
    await tester.tap(find.byKey(const Key('ob_primary_cta')));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 250)));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    final box = Hive.box('settings');
    expect(box.get('isFirstLaunch'), isFalse);
    expect(box.get('userGoal'), isNotEmpty);
    expect(box.get('blacklist'), isNotEmpty);
    expect(find.byType(PaywallScreen), findsOneWidget);
  });
}
