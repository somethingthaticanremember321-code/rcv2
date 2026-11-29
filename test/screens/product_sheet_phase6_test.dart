import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yuck/models/product_facts.dart';
import 'package:yuck/models/product_verdict.dart';
import 'package:yuck/providers/user_provider.dart';
import 'package:yuck/screens/alternatives_list_screen.dart';
import 'package:yuck/screens/product_sheet.dart';
import 'package:yuck/services/legacy_verdict_adapter.dart';
import 'package:yuck/widgets/sheet/share_card.dart';

void main() {
  group('Phase 6: Product Sheet & Legacy Adapter Tests', () {
    test('LegacyVerdictAdapter converts v1 JSON correctly', () {
      final legacyV1 = {
        'health_rating': 4.2,
        'red_flags': ['High sugar (32g)', 'Palm oil', 'Artificial flavor E102'],
        'positive_aspects': ['Source of calcium'],
        'plain_english_breakdown': 'A heavily sweetened snack bar with minimal real fruit.',
        'brutal_roast': 'More candy bar than health snack.',
        'better_alternatives': [
          {'name': 'Whole Nut Bar', 'brand': 'Kind', 'score': 78, 'reason': 'less_sugar'}
        ],
        'manufacturing_process': 'Industrial extrusion at high temperature',
        'toxicity_score': 6.5,
      };

      final verdict = LegacyVerdictAdapter.fromV1(legacyV1);

      expect(verdict.score, equals(42));
      expect(verdict.verdict, equals(Verdict.poor));
      expect(verdict.negatives.length, equals(3));
      expect(verdict.positives.length, equals(1));
      expect(verdict.overview, contains('heavily sweetened snack bar'));
      expect(verdict.roast, equals('More candy bar than health snack.'));
      expect(verdict.alternatives.length, equals(1));
      expect(verdict.alternatives.first.name, equals('Whole Nut Bar'));
    });

    testWidgets('ProductSheet renders legacy scans with 0 bloat words', (tester) async {
      final legacyV1 = {
        'health_rating': 3.5,
        'red_flags': ['High sugar', 'Sodium nitrite'],
        'plain_english_breakdown': 'Processed meat stick high in sodium and preservatives.',
        'brutal_roast': 'Salt stick disguised as protein.',
        'better_alternatives': [
          {'name': 'Organic Jerky', 'score': 80}
        ],
      };

      final facts = LegacyVerdictAdapter.factsFromV1(
        name: 'Salami Stick',
        brand: 'MeatCo',
        json: legacyV1,
      );
      final verdict = LegacyVerdictAdapter.fromV1(legacyV1);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            languageProvider.overrideWith((ref) => 'en'),
            userPlanProvider.overrideWith((ref) => UserPlan.pro),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: ProductSheet(
                facts: facts,
                verdict: verdict,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Product and score rendered
      expect(find.text('Salami Stick'), findsOneWidget);
      expect(find.text('MeatCo'), findsOneWidget);
      expect(find.text('35/100'), findsOneWidget);

      // Verify no banned bloat words
      expect(find.textContaining('Manufacturing'), findsNothing);
      expect(find.textContaining('Concentration'), findsNothing);
      expect(find.textContaining('Toxicity'), findsNothing);
      expect(find.textContaining('Ancestral'), findsNothing);

      // Verify overview and roast
      expect(find.text('Processed meat stick high in sodium and preservatives.'), findsOneWidget);
      expect(find.text('“Salt stick disguised as protein.”'), findsOneWidget);

      // Tap See All opens AlternativesListScreen
      final seeAllBtn = find.text('See all');
      expect(seeAllBtn, findsOneWidget);
      await tester.tap(seeAllBtn);
      await tester.pumpAndSettle();

      expect(find.byType(AlternativesListScreen), findsOneWidget);
    });

    testWidgets('ShareCard renders cleanly', (tester) async {
      const facts = ProductFacts(
        name: 'Choco Crisp',
        brand: 'SweetCo',
        category: ProductCategory.food,
        additives: [],
      );
      const verdict = ProductVerdict(
        score: 18,
        verdict: Verdict.bad,
        negatives: [
          FactRowData(
            id: 'sugar',
            labelKey: 'row_sugar',
            descKey: 'desc_sugar_high',
            valueText: '50 g',
            level: Level.bad,
          ),
        ],
        roast: 'Basically sugar wearing a coat.',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: ShareCard(
                facts: facts,
                verdict: verdict,
                lang: 'en',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Choco Crisp'), findsOneWidget);
      expect(find.text('SweetCo'), findsOneWidget);
      expect(find.text('18/100'), findsOneWidget);
      expect(find.text('“Basically sugar wearing a coat.”'), findsOneWidget);
      expect(find.byKey(const Key('viral_share_card')), findsOneWidget);
      expect(find.text('yuck-5e75e.web.app'), findsOneWidget);
    });
  });
}
