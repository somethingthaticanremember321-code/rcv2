import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yuck/models/product_facts.dart';
import 'package:yuck/models/product_verdict.dart';
import 'package:yuck/services/share_service.dart';
import 'package:yuck/widgets/sheet/share_card.dart';

void main() {
  Widget wrapCard(Widget child, {ThemeData? theme}) {
    return MaterialApp(
      theme: theme ?? ThemeData.light(),
      home: Scaffold(
        body: Center(child: child),
      ),
    );
  }

  group('ShareCard', () {
    testWidgets(
      'low-score (18/100) shows HARD PASS, up to 3 negatives, roast, yuck-5e75e.web.app, and never yuckapp.com',
      (tester) async {
        const facts = ProductFacts(
          name: 'Choco Crunch Bombs',
          brand: 'SugarLab',
          category: ProductCategory.food,
        );
        const verdict = ProductVerdict(
          score: 18,
          verdict: Verdict.bad,
          negatives: [
            FactRowData(
              id: 'sugar',
              labelKey: 'row_sugar',
              descKey: 'desc_sugar_high',
              valueText: '42 g',
              level: Level.bad,
            ),
            FactRowData(
              id: 'additives',
              labelKey: 'row_additives',
              descKey: 'desc_additives_high',
              valueText: '4',
              level: Level.bad,
            ),
            FactRowData(
              id: 'sat_fat',
              labelKey: 'row_sat_fat',
              descKey: 'desc_sat_fat_high',
              valueText: '14 g',
              level: Level.moderate,
            ),
            FactRowData(
              id: 'salt',
              labelKey: 'row_salt',
              descKey: 'desc_salt_high',
              valueText: '2.4 g',
              level: Level.bad,
            ),
          ],
          roast: 'Basically candy cosplaying as breakfast.',
        );

        await tester.pumpWidget(
          wrapCard(
            const ShareCard(
              facts: facts,
              verdict: verdict,
              lang: 'en',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('viral_share_card')), findsOneWidget);
        expect(find.text('Yuck!'), findsOneWidget);
        expect(find.text('HARD PASS'), findsOneWidget);
        expect(find.text('Choco Crunch Bombs'), findsOneWidget);
        expect(find.text('SugarLab'), findsOneWidget);
        expect(find.text('18/100'), findsOneWidget);

        // Shows up to 3 negatives and omits the 4th
        expect(find.text('Negatives'), findsOneWidget);
        expect(find.text('Sugar'), findsOneWidget);
        expect(find.text('Additives'), findsOneWidget);
        expect(find.text('Saturated fat'), findsOneWidget);
        expect(find.text('Salt'), findsNothing);

        // Roast & branded footer
        expect(
          find.text('“Basically candy cosplaying as breakfast.”'),
          findsOneWidget,
        );
        expect(find.text('yuck-5e75e.web.app'), findsOneWidget);
        expect(
          find.text('Scanned with Yuck! — Check food & skincare'),
          findsOneWidget,
        );

        // Old dead branding must never appear
        expect(find.textContaining('yuckapp.com'), findsNothing);
        expect(find.text('Yuck Health App'), findsNothing);
      },
    );

    testWidgets(
      'high-score (92/100) shows CLEAN PICK, positives, and localized fallback quote when roast is empty',
      (tester) async {
        const facts = ProductFacts(
          name: 'Organic Rolled Oats',
          brand: 'PureHarvest',
          category: ProductCategory.food,
        );
        const verdict = ProductVerdict(
          score: 92,
          verdict: Verdict.excellent,
          positives: [
            FactRowData(
              id: 'fiber',
              labelKey: 'row_fiber',
              descKey: 'desc_fiber_high',
              valueText: '10 g',
              level: Level.good,
            ),
            FactRowData(
              id: 'protein',
              labelKey: 'row_protein',
              descKey: 'desc_protein_high',
              valueText: '13 g',
              level: Level.good,
            ),
          ],
          roast: '',
        );

        await tester.pumpWidget(
          wrapCard(
            const ShareCard(
              facts: facts,
              verdict: verdict,
              lang: 'en',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('viral_share_card')), findsOneWidget);
        expect(find.text('CLEAN PICK'), findsOneWidget);
        expect(find.text('92/100'), findsOneWidget);
        expect(find.text('Positives'), findsOneWidget);
        expect(find.text('Fibre'), findsOneWidget);
        expect(find.text('Protein'), findsOneWidget);
        expect(
          find.text(
            '“Clean ingredients with minimal processing — solid pantry find.”',
          ),
          findsOneWidget,
        );
        expect(find.text('yuck-5e75e.web.app'), findsOneWidget);
        expect(find.textContaining('yuckapp.com'), findsNothing);
      },
    );

    testWidgets(
      'mid-score (55/100) shows WATCH OUT and warn fallback quote',
      (tester) async {
        const facts = ProductFacts(
          name: 'Granola Crunch',
          brand: 'MorningCo',
          category: ProductCategory.food,
        );
        const verdict = ProductVerdict(
          score: 55,
          verdict: Verdict.good,
          negatives: [
            FactRowData(
              id: 'sugar',
              labelKey: 'row_sugar',
              descKey: 'desc_sugar_mod',
              valueText: '16 g',
              level: Level.moderate,
            ),
          ],
        );

        await tester.pumpWidget(
          wrapCard(
            const ShareCard(
              facts: facts,
              verdict: verdict,
              lang: 'en',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('WATCH OUT'), findsOneWidget);
        expect(find.text('55/100'), findsOneWidget);
        expect(
          find.text(
            '“Worth a closer look at those hidden ingredients before you buy.”',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Arabic (ar) renders RTL with خيار نظيف and تجنّب cleanly with zero overflow',
      (tester) async {
        const cleanFacts = ProductFacts(
          name: 'شوفان عضوي كامل',
          brand: 'الطبيعة',
          category: ProductCategory.food,
        );
        const cleanVerdict = ProductVerdict(
          score: 92,
          verdict: Verdict.excellent,
          positives: [
            FactRowData(
              id: 'fiber',
              labelKey: 'row_fiber',
              descKey: 'desc_fiber_high',
              valueText: '10 g',
              level: Level.good,
            ),
          ],
        );

        await tester.pumpWidget(
          wrapCard(
            const ShareCard(
              facts: cleanFacts,
              verdict: cleanVerdict,
              lang: 'ar',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('خيار نظيف'), findsOneWidget);
        expect(find.text('92/100'), findsOneWidget);
        expect(find.text('yuck-5e75e.web.app'), findsOneWidget);
        expect(
          find.text('تم الفحص عبر Yuck! — افحص الغذاء والبشرة'),
          findsOneWidget,
        );

        final cleanDirectionality = tester.widget<Directionality>(
          find
              .ancestor(
                of: find.byKey(const Key('viral_share_card')),
                matching: find.byType(Directionality),
              )
              .first,
        );
        expect(cleanDirectionality.textDirection, TextDirection.rtl);

        // Low-score Arabic card
        const badFacts = ProductFacts(
          name: 'بسكويت محلى',
          brand: 'سناك',
          category: ProductCategory.food,
        );
        const badVerdict = ProductVerdict(
          score: 18,
          verdict: Verdict.bad,
          negatives: [
            FactRowData(
              id: 'sugar',
              labelKey: 'row_sugar',
              descKey: 'desc_sugar_high',
              valueText: '40 g',
              level: Level.bad,
            ),
            FactRowData(
              id: 'additives',
              labelKey: 'row_additives',
              descKey: 'desc_additives_high',
              valueText: '3',
              level: Level.bad,
            ),
          ],
        );

        await tester.pumpWidget(
          wrapCard(
            const ShareCard(
              facts: badFacts,
              verdict: badVerdict,
              lang: 'ar',
            ),
            theme: ThemeData.dark(),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('تجنّب'), findsOneWidget);
        expect(find.text('18/100'), findsOneWidget);
        expect(find.text('السلبيات'), findsOneWidget);
      },
    );
  });

  group('ShareService.buildShareCaption', () {
    test('uses https://yuck-5e75e.web.app/ and omits legacy text and emojis', () {
      final lowCaption = ShareService.buildShareCaption(
        productName: 'Choco Crisp',
        score: 18,
        brand: 'SweetCo',
      );
      expect(lowCaption, contains('Choco Crisp (SweetCo)'));
      expect(lowCaption, contains('18/100'));
      expect(lowCaption, contains('https://yuck-5e75e.web.app/'));
      expect(lowCaption, isNot(contains('Yuck Health Scanner')));
      expect(lowCaption, isNot(contains('🚨')));

      final highCaption = ShareService.buildShareCaption(
        productName: 'Pure Oats',
        score: 92,
      );
      expect(highCaption, contains('Clean find on Yuck!'));
      expect(highCaption, contains('92/100'));
      expect(highCaption, contains('https://yuck-5e75e.web.app/'));

      final fallbackCaption = ShareService.buildShareCaption(
        productName: 'Snack Bar',
      );
      expect(fallbackCaption, contains('Snack Bar'));
      expect(fallbackCaption, contains('https://yuck-5e75e.web.app/'));
      expect(fallbackCaption, isNot(contains('🚨')));
    });
  });
}
