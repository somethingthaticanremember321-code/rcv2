import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:yuck/models/product_facts.dart';
import 'package:yuck/models/product_verdict.dart';
import 'package:yuck/providers/user_provider.dart';
import 'package:yuck/screens/scanner_screen.dart';
import 'package:yuck/services/scan_controller.dart';
import 'package:yuck/services/translation_service.dart';
import 'package:yuck/widgets/scan/scan_loading_overlay.dart';

void main() {
  group('Phase 7: ScannerScreen UI & Overlay Tests', () {
    testWidgets('ScannerScreen renders top action buttons and corner reticle', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            languageProvider.overrideWith((ref) => 'en'),
            userPlanProvider.overrideWith((ref) => UserPlan.pro),
          ],
          child: const MaterialApp(
            home: ScannerScreen(isStandalone: false),
          ),
        ),
      );

      await tester.pump();

      // Top action bar buttons exist
      expect(find.byIcon(PhosphorIcons.flashlight()), findsOneWidget);
      expect(find.byIcon(PhosphorIcons.speakerHigh(PhosphorIconsStyle.fill)), findsOneWidget);
      expect(find.byIcon(PhosphorIcons.magnifyingGlass()), findsOneWidget);

      // Hint is displayed when idle
      expect(find.text('Point at a barcode'), findsOneWidget);
    });

    testWidgets('ScanLoadingOverlay appears when product is scored', (tester) async {
      final initialFoodFacts = ProductFacts(
        name: 'Dark Chocolate 85%',
        brand: 'Lindt',
        barcode: '3046920028363',
        category: ProductCategory.food,
        nutrition: const NutritionPer100(sugarG: 14.0),
        sources: const {'db': FactSource.database},
      );
      const initialVerdict = ProductVerdict(
        score: 72,
        verdict: Verdict.good,
        negatives: [],
        positives: [],
        overview: 'Rich in cocoa with moderate sugar.',
        alternatives: [],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            languageProvider.overrideWith((ref) => 'en'),
            userPlanProvider.overrideWith((ref) => UserPlan.pro),
          ],
          child: const MaterialApp(
            home: ScannerScreen(isStandalone: false),
          ),
        ),
      );

      await tester.pump();

      // Initially no loading overlay
      expect(find.byType(ScanLoadingOverlay), findsNothing);

      // Simulate scanController transitioning to scored
      final element = tester.element(find.byType(ScannerScreen));
      final container = ProviderScope.containerOf(element);
      container.read(scanControllerProvider.notifier).state = ScanState(
        status: ScanStatus.scored,
        barcode: '3046920028363',
        facts: initialFoodFacts,
        verdict: initialVerdict,
      );

      await tester.pump();

      // ScanLoadingOverlay is now visible!
      expect(find.byType(ScanLoadingOverlay), findsOneWidget);
      expect(find.text('Dark Chocolate 85%'), findsOneWidget);
      expect(find.text('AI Nutrition Audit in Progress'), findsOneWidget);
    });
  });

  group('Phase 8: ScannerScreen Mode Switcher, RTL & Reduced Motion Tests', () {
    testWidgets(
      'Mode segments meet >= 48dp tap height and toggle hint & capture button',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              languageProvider.overrideWith((ref) => 'en'),
              userPlanProvider.overrideWith((ref) => UserPlan.pro),
            ],
            child: const MaterialApp(
              home: ScannerScreen(isStandalone: false),
            ),
          ),
        );

        await tester.pump();

        final barcodeModeFinder = find.byKey(const Key('scanner_mode_barcode'));
        final labelModeFinder = find.byKey(const Key('scanner_mode_label'));
        final captureBtnFinder =
            find.byKey(const Key('scanner_capture_label_btn'));

        expect(barcodeModeFinder, findsOneWidget);
        expect(labelModeFinder, findsOneWidget);
        expect(tester.getSize(barcodeModeFinder).height,
            greaterThanOrEqualTo(48.0));
        expect(
            tester.getSize(labelModeFinder).height, greaterThanOrEqualTo(48.0));

        // Defaults to Barcode mode
        expect(find.text('Point at a barcode'), findsOneWidget);
        expect(captureBtnFinder, findsNothing);

        // Switch to Scan Label mode
        await tester.tap(labelModeFinder);
        await tester.pump();

        expect(find.text('Point at a barcode'), findsNothing);
        expect(
          find.text('Snap a clear photo of the ingredients list'),
          findsOneWidget,
        );
        expect(captureBtnFinder, findsOneWidget);
        expect(
          tester.getSize(captureBtnFinder).height,
          greaterThanOrEqualTo(48.0),
        );

        // Switch back to Barcode mode
        await tester.tap(barcodeModeFinder);
        await tester.pump();

        expect(find.text('Point at a barcode'), findsOneWidget);
        expect(
          find.text('Snap a clear photo of the ingredients list'),
          findsNothing,
        );
        expect(captureBtnFinder, findsNothing);
      },
    );

    testWidgets('Arabic RTL renders localized mode labels cleanly',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            languageProvider.overrideWith((ref) => 'ar'),
            userPlanProvider.overrideWith((ref) => UserPlan.pro),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: ScannerScreen(isStandalone: false),
            ),
          ),
        ),
      );

      await tester.pump();

      expect(
        find.text(TranslationService.tr('ar', 'scan_mode_barcode')),
        findsOneWidget,
      );
      expect(
        find.text(TranslationService.tr('ar', 'scan_mode_label')),
        findsOneWidget,
      );
      expect(
        find.text(TranslationService.tr('ar', 'scan_hint_point')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('scanner_mode_label')));
      await tester.pump();

      expect(
        find.text(TranslationService.tr('ar', 'scan_hint_label')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('scanner_capture_label_btn')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Reduced motion (disableAnimations: true) renders cleanly',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            languageProvider.overrideWith((ref) => 'en'),
            userPlanProvider.overrideWith((ref) => UserPlan.pro),
          ],
          child: const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: ScannerScreen(isStandalone: false),
            ),
          ),
        ),
      );

      await tester.pump();

      expect(find.text('Point at a barcode'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('scanner_mode_label')));
      await tester.pump();

      expect(
        find.byKey(const Key('scanner_capture_label_btn')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
