import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:yuck/models/scan_item.dart';
import 'package:yuck/providers/user_provider.dart';
import 'package:yuck/screens/dietitian_screen.dart';
import 'package:yuck/screens/monthly_report_screen.dart';
import 'package:yuck/services/storage_service.dart';
import 'package:yuck/services/translation_service.dart';

class _FakeStorageService extends StateNotifier<List<ScanItem>>
    implements StorageService {
  _FakeStorageService([super.items = const []]);

  @override
  Ref get ref => throw UnimplementedError();

  @override
  bool get canLogScan => true;

  @override
  bool logScan(ScanItem item) {
    state = [item, ...state];
    return true;
  }

  @override
  void toggleFavorite(int index) {}

  @override
  void removeScan(int index) {}

  @override
  void clearAll() {
    state = [];
  }

  @override
  List<ScanItem> get favorites => state.where((e) => e.isFavorite).toList();

  @override
  double getAverageHealthScore() => 0.0;

  @override
  double get bestScore => 0.0;

  @override
  double get worstScore => 0.0;

  @override
  int get totalScans => state.length;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  final now = DateTime.now();
  final sampleScans = <ScanItem>[
    ScanItem(
      productName: 'Plain Greek Yogurt',
      score100: 92,
      novaScore: 1,
      timestamp: now,
    ),
    ScanItem(
      productName: 'Ultra Sugar Cereal',
      score100: 18,
      novaScore: 4,
      timestamp: now,
    ),
  ];

  group('DietitianScreen', () {
    testWidgets(
      'Pro empty state renders contextual swap chip for worst item and tapping sends prompt',
      (tester) async {
        String? sentPrompt;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              languageProvider.overrideWith((ref) => 'en'),
              userPlanProvider.overrideWith((ref) => UserPlan.pro),
              storageProvider
                  .overrideWith((ref) => _FakeStorageService(sampleScans)),
            ],
            child: MaterialApp(
              home: DietitianScreen(
                onSendOverride: (prompt) async {
                  sentPrompt = prompt;
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('dietitian_starter_chips')), findsOneWidget);
        expect(find.byKey(const Key('dietitian_chip_0')), findsOneWidget);
        expect(find.byKey(const Key('dietitian_chip_1')), findsOneWidget);
        expect(find.byKey(const Key('dietitian_chip_2')), findsOneWidget);

        const expectedSwapPrompt = 'Find a cleaner swap for Ultra Sugar Cereal';
        expect(find.text(expectedSwapPrompt), findsOneWidget);
        expect(
          find.text(TranslationService.tr('en', 'dietitian_chip_pantry')),
          findsOneWidget,
        );
        expect(
          find.text(TranslationService.tr('en', 'dietitian_chip_skincare')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('dietitian_chip_0')));
        await tester.pumpAndSettle();

        expect(sentPrompt, expectedSwapPrompt);
        expect(find.text(expectedSwapPrompt), findsOneWidget);
      },
    );

    testWidgets(
      'Pro empty state with no scan history renders 2 clean localized chips',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              languageProvider.overrideWith((ref) => 'en'),
              userPlanProvider.overrideWith((ref) => UserPlan.pro),
              storageProvider.overrideWith((ref) => _FakeStorageService([])),
            ],
            child: const MaterialApp(
              home: DietitianScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('dietitian_starter_chips')), findsOneWidget);
        expect(find.byKey(const Key('dietitian_chip_0')), findsOneWidget);
        expect(find.byKey(const Key('dietitian_chip_1')), findsOneWidget);
        expect(find.byKey(const Key('dietitian_chip_2')), findsNothing);
      },
    );

    testWidgets(
      'DietitianScreen renders Arabic RTL starter chips cleanly without overflow',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 780));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              languageProvider.overrideWith((ref) => 'ar'),
              userPlanProvider.overrideWith((ref) => UserPlan.pro),
              storageProvider
                  .overrideWith((ref) => _FakeStorageService(sampleScans)),
            ],
            child: const MaterialApp(
              home: DietitianScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final dir = tester.widget<Directionality>(
          find
              .descendant(
                of: find.byType(DietitianScreen),
                matching: find.byType(Directionality),
              )
              .first,
        );
        expect(dir.textDirection, TextDirection.rtl);

        expect(
          find.text(
            TranslationService.tr('ar', 'dietitian_chip_swap')
                .replaceAll('{name}', 'Ultra Sugar Cereal'),
          ),
          findsOneWidget,
        );
        expect(
          find.text(TranslationService.tr('ar', 'dietitian_chip_pantry')),
          findsOneWidget,
        );
        expect(
          find.text(TranslationService.tr('ar', 'dietitian_chip_skincare')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('MonthlyReportScreen', () {
    const bannedEmojis = ['📊', '🔥', '✅', '⚠️', '🏆', '💀', '💡'];

    void expectNoRawEmojis(WidgetTester tester) {
      final textWidgets = tester.widgetList<Text>(find.byType(Text));
      for (final t in textWidgets) {
        final data = t.data ?? '';
        for (final emoji in bannedEmojis) {
          expect(
            data.contains(emoji),
            isFalse,
            reason: 'Found raw emoji "$emoji" in Text("$data")',
          );
        }
      }
    }

    testWidgets(
      'Free user sees Pro preview gate with sample grade card and unlock button',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              languageProvider.overrideWith((ref) => 'en'),
              userPlanProvider.overrideWith((ref) => UserPlan.free),
              storageProvider
                  .overrideWith((ref) => _FakeStorageService(sampleScans)),
            ],
            child: const MaterialApp(
              home: MonthlyReportScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('B+ · 81/100'), findsOneWidget);
        expect(
          find.text(TranslationService.tr('en', 'monthly_pro_preview_title')),
          findsOneWidget,
        );
        expect(
          find.text(TranslationService.tr('en', 'monthly_pro_preview_sub')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('monthly_report_unlock_pro_btn')),
          findsOneWidget,
        );
        expect(
          find.text(TranslationService.tr('en', 'btn_get_pro')),
          findsOneWidget,
        );
        expectNoRawEmojis(tester);
      },
    );

    testWidgets(
      'Pro user sees localized full monthly report with PhosphorIcons and zero raw emojis',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              languageProvider.overrideWith((ref) => 'en'),
              userPlanProvider.overrideWith((ref) => UserPlan.pro),
              healthProfileProvider.overrideWith((ref) => HealthProfile.diabetes),
              storageProvider
                  .overrideWith((ref) => _FakeStorageService(sampleScans)),
            ],
            child: const MaterialApp(
              home: MonthlyReportScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('monthly_report_unlock_pro_btn')),
          findsNothing,
        );
        expect(
          find.text(TranslationService.tr('en', 'monthly_report_title')),
          findsOneWidget,
        );
        expect(
          find.text(TranslationService.tr('en', 'monthly_report_total_scans')),
          findsOneWidget,
        );
        expect(
          find.text(TranslationService.tr('en', 'monthly_report_week_streak')),
          findsOneWidget,
        );
        expect(
          find.text(TranslationService.tr('en', 'monthly_report_clean_finds')),
          findsOneWidget,
        );
        expect(
          find.text(TranslationService.tr('en', 'monthly_report_toxin_flags')),
          findsOneWidget,
        );
        expect(
          find.byIcon(PhosphorIcons.chartBar(PhosphorIconsStyle.bold)),
          findsOneWidget,
        );
        expectNoRawEmojis(tester);

        // Scroll down the ListView to verify below-the-fold cards
        final avgProcessingFinder = find.text(
          TranslationService.tr('en', 'monthly_report_avg_processing'),
        );
        await tester.scrollUntilVisible(
          avgProcessingFinder,
          200,
          scrollable: find.byType(Scrollable),
        );
        expect(avgProcessingFinder, findsOneWidget);

        final bestFinder = find.text('Plain Greek Yogurt');
        await tester.scrollUntilVisible(
          bestFinder,
          200,
          scrollable: find.byType(Scrollable),
        );
        expect(bestFinder, findsOneWidget);
        expect(
          find.byIcon(PhosphorIcons.trophy(PhosphorIconsStyle.bold)),
          findsOneWidget,
        );

        final worstFinder = find.text('Ultra Sugar Cereal');
        await tester.scrollUntilVisible(
          worstFinder,
          200,
          scrollable: find.byType(Scrollable),
        );
        expect(worstFinder, findsOneWidget);

        final tipFinder = find.text(
          TranslationService.tr('en', 'monthly_tip_diabetes'),
        );
        await tester.scrollUntilVisible(
          tipFinder,
          200,
          scrollable: find.byType(Scrollable),
        );
        expect(tipFinder, findsOneWidget);

        expect(
          find.byIcon(PhosphorIcons.lightbulb(PhosphorIconsStyle.fill)),
          findsOneWidget,
        );
        expectNoRawEmojis(tester);
      },
    );

    testWidgets(
      'Pro user with no scans this month sees localized empty state',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              languageProvider.overrideWith((ref) => 'en'),
              userPlanProvider.overrideWith((ref) => UserPlan.pro),
              storageProvider.overrideWith((ref) => _FakeStorageService([])),
            ],
            child: const MaterialApp(
              home: MonthlyReportScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(
              TranslationService.tr('en', 'monthly_report_no_scans_title')),
          findsOneWidget,
        );
        expect(
          find.text(
              TranslationService.tr('en', 'monthly_report_no_scans_desc')),
          findsOneWidget,
        );
        expectNoRawEmojis(tester);
      },
    );

    testWidgets(
      'MonthlyReportScreen renders Arabic RTL cleanly without overflow or raw emojis',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 780));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              languageProvider.overrideWith((ref) => 'ar'),
              userPlanProvider.overrideWith((ref) => UserPlan.pro),
              storageProvider
                  .overrideWith((ref) => _FakeStorageService(sampleScans)),
            ],
            child: const MaterialApp(
              home: MonthlyReportScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final dir = tester.widget<Directionality>(
          find
              .descendant(
                of: find.byType(MonthlyReportScreen),
                matching: find.byType(Directionality),
              )
              .first,
        );
        expect(dir.textDirection, TextDirection.rtl);

        expect(
          find.text(TranslationService.tr('ar', 'monthly_report_title')),
          findsOneWidget,
        );
        expect(
          find.text(TranslationService.tr('ar', 'monthly_report_total_scans')),
          findsOneWidget,
        );
        expect(
          find.text(TranslationService.tr('ar', 'monthly_report_clean_finds')),
          findsOneWidget,
        );
        expectNoRawEmojis(tester);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
