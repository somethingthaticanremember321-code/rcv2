import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yuck/models/product_facts.dart';
import 'package:yuck/models/product_verdict.dart';
import 'package:yuck/providers/user_provider.dart';
import 'package:yuck/screens/product_sheet.dart';
import 'package:yuck/widgets/sheet/row_detail_sheet.dart';
import 'package:yuck/widgets/ui/fact_row.dart';
import 'package:yuck/widgets/ui/product_header.dart';

void main() {
  const sampleFacts = ProductFacts(
    name: 'Almond Crunch Bar',
    brand: 'Nature Bites',
    category: ProductCategory.food,
    nutrition: NutritionPer100(
      kcal: 450,
      sugarG: 28,
      satFatG: 7,
      saltG: 0.1,
      fiberG: 4.5,
      proteinG: 9.0,
    ),
    additives: [],
  );

  final sampleVerdict = ProductVerdict(
    score: 64,
    verdict: Verdict.good,
    servingSizeText: 'per 100 g',
    negatives: const [
      FactRowData(
        id: 'sugar',
        labelKey: 'row_sugar',
        descKey: 'desc_sugar_high',
        valueText: '28 g',
        level: Level.bad,
        scalePosition: 0.7,
      ),
      FactRowData(
        id: 'sat_fat',
        labelKey: 'row_sat_fat',
        descKey: 'desc_sat_fat_mod',
        valueText: '7 g',
        level: Level.moderate,
        scalePosition: 0.5,
      ),
    ],
    positives: const [
      FactRowData(
        id: 'protein',
        labelKey: 'row_protein',
        descKey: 'desc_protein_high',
        valueText: '9 g',
        level: Level.good,
        scalePosition: 0.9,
      ),
      FactRowData(
        id: 'fiber',
        labelKey: 'row_fiber',
        descKey: 'desc_fiber_high',
        valueText: '4.5 g',
        level: Level.good,
        scalePosition: 0.8,
      ),
    ],
    overview: 'A crunchy snack with good protein but high sugar.',
    roast: 'Sweet as candy with a protein disguise.',
  );

  Widget createTestWidget({
    Locale locale = const Locale('en'),
    double textScaleFactor = 1.0,
    String? avoidListWarning,
  }) {
    return ProviderScope(
      overrides: [
        languageProvider.overrideWith((ref) => locale.languageCode),
      ],
      child: MaterialApp(
        locale: locale,
        home: MediaQuery(
          data: MediaQueryData(
            textScaler: TextScaler.linear(textScaleFactor),
            size: const Size(400, 900),
          ),
          child: Scaffold(
            body: ProductSheet(
              facts: sampleFacts,
              verdict: sampleVerdict,
              avoidListWarning: avoidListWarning,
            ),
          ),
        ),
      ),
    );
  }

  group('ProductSheet Widget Tests', () {
    testWidgets('Header and both fact sections render correctly', (tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Product header info
      expect(find.text('Almond Crunch Bar'), findsOneWidget);
      expect(find.text('Nature Bites'), findsOneWidget);
      expect(find.byType(ProductHeader), findsOneWidget);

      // Negatives and Positives sections
      expect(find.text('Negatives'), findsOneWidget);
      expect(find.text('Positives'), findsOneWidget);
      expect(find.byType(FactRow), findsNWidgets(4));

      // In short overview & roast
      expect(find.text('In short'), findsOneWidget);
      expect(find.text('A crunchy snack with good protein but high sugar.'), findsOneWidget);
      expect(find.text('“Sweet as candy with a protein disguise.”'), findsOneWidget);
    });

    testWidgets('Avoid list banner renders when present', (tester) async {
      await tester.pumpWidget(createTestWidget(avoidListWarning: 'palm oil'));
      await tester.pumpAndSettle();

      expect(find.textContaining('palm oil'), findsOneWidget);
    });

    testWidgets('Tapping a fact row opens RowDetailSheet', (tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      final firstFactRow = find.byType(FactRow).first;
      await tester.tap(firstFactRow);
      await tester.pumpAndSettle();

      // RowDetailSheet modal should be shown
      expect(find.byType(RowDetailSheet), findsOneWidget);
    });

    testWidgets('RTL Arabic renders without overflow', (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestWidget(locale: const Locale('ar')));
      await tester.pumpAndSettle();

      expect(find.byType(ProductSheet), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('1.6x large accessibility text renders without overflow', (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestWidget(textScaleFactor: 1.6));
      await tester.pumpAndSettle();

      expect(find.byType(ProductSheet), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
