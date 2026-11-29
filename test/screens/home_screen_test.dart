import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:yuck/models/scan_item.dart';
import 'package:yuck/providers/user_provider.dart';
import 'package:yuck/screens/home_screen.dart';
import 'package:yuck/services/storage_service.dart';
import 'package:yuck/widgets/ui/product_tile.dart';

class FakeStorageService extends StateNotifier<List<ScanItem>> implements StorageService {
  FakeStorageService([super.items = const []]);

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
  void toggleFavorite(int index) {
    if (index >= 0 && index < state.length) {
      final copy = List<ScanItem>.from(state);
      copy[index].isFavorite = !copy[index].isFavorite;
      state = copy;
    }
  }

  @override
  void removeScan(int index) {
    if (index >= 0 && index < state.length) {
      final copy = List<ScanItem>.from(state);
      copy.removeAt(index);
      state = copy;
    }
  }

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
  group('Phase 8: HomeScreen Dashboard Tests', () {
    testWidgets('HomeScreen renders all 5 sections and contains ZERO Food/Beauty split buttons', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            languageProvider.overrideWith((ref) => 'en'),
            storageProvider.overrideWith((ref) => FakeStorageService([])),
          ],
          child: const MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      await tester.pump();

      // Section 1: Greeting + Bell + Search bar
      expect(find.byIcon(PhosphorIcons.bell(PhosphorIconsStyle.bold)), findsOneWidget);
      expect(find.byKey(const Key('home_search_bar')), findsOneWidget);
      expect(find.text('Search a product...'), findsOneWidget);

      // Section 2: Two action buttons: "Scan" & "Type a name"
      expect(find.byKey(const Key('home_action_scan')), findsOneWidget);
      expect(find.byKey(const Key('home_action_type')), findsOneWidget);
      expect(find.text('Scan'), findsOneWidget);
      expect(find.text('Type a name'), findsOneWidget);

      // CRITICAL CONSTRAINT: ZERO separate Food/Beauty buttons
      expect(find.textContaining('Food & Drinks'), findsNothing);
      expect(find.textContaining('Skin & Beauty'), findsNothing);
      expect(find.textContaining('Scan Cosmetic'), findsNothing);

      // Section 2b: Scan Quota & Pro strip shown cleanly for free users
      expect(find.byKey(const Key('home_pro_quota_strip')), findsOneWidget);
      expect(find.text('Unlock Pro'), findsOneWidget);

      // Section 3: "Your pantry" section
      expect(find.text('Your pantry'), findsOneWidget);

      // Section 4: "Recent" section
      expect(find.text('Recent'), findsOneWidget);

      // Section 5: "Tip of the day" card
      expect(find.byKey(const Key('home_tip_card')), findsOneWidget);
      expect(find.text('Tip of the day'), findsOneWidget);
    });

    testWidgets('HomeScreen displays empty pantry state when there are no scans', (tester) async {
      bool scannerTriggered = false;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            languageProvider.overrideWith((ref) => 'en'),
            storageProvider.overrideWith((ref) => FakeStorageService([])),
          ],
          child: MaterialApp(
            home: HomeScreen(
              onOpenScanner: () {
                scannerTriggered = true;
              },
            ),
          ),
        ),
      );

      await tester.pump();

      expect(find.byKey(const Key('home_pantry_empty_card')), findsOneWidget);
      expect(find.text('Scan your first product to see your pantry score'), findsOneWidget);

      // Tapping empty card triggers scanner
      await tester.tap(find.byKey(const Key('home_pantry_empty_card')));
      await tester.pump();
      expect(scannerTriggered, isTrue);
    });

    testWidgets('HomeScreen displays active pantry card with 30-day average and product tiles', (tester) async {
      final now = DateTime.now();
      final sampleScans = [
        ScanItem(
          productName: 'Organic Olive Oil',
          brand: 'Terra Delyssa',
          barcode: '6194018700010',
          score100: 85,
          healthScore: 8.5,
          timestamp: now.subtract(const Duration(days: 2)),
        ),
        ScanItem(
          productName: 'Whole Grain Bread',
          brand: 'Dave\'s Killer',
          barcode: '013764027053',
          score100: 45,
          healthScore: 4.5,
          timestamp: now.subtract(const Duration(days: 5)),
        ),
        ScanItem(
          productName: 'Cola Soda',
          brand: 'Generic Brand',
          barcode: '049000028904',
          score100: 15,
          healthScore: 1.5,
          timestamp: now.subtract(const Duration(days: 10)),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            languageProvider.overrideWith((ref) => 'en'),
            storageProvider.overrideWith((ref) => FakeStorageService(sampleScans)),
          ],
          child: const MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      await tester.pump();

      // Active pantry card renders
      expect(find.byKey(const Key('home_pantry_active_card')), findsOneWidget);
      expect(find.text('3 products'), findsOneWidget);

      // (85 + 45 + 15) / 3 = 48.33 -> 48/100 Poor (pantry has 1, bread has 1)
      expect(find.text('48/100'), findsOneWidget);
      expect(find.text('Poor'), findsNWidgets(2));

      // Pantry grade badge & red flags caught pill
      expect(find.byKey(const Key('home_pantry_grade_badge')), findsOneWidget);
      expect(find.text('Grade D'), findsOneWidget);
      expect(find.byKey(const Key('home_red_flags_caught')), findsOneWidget);
      expect(find.byIcon(PhosphorIcons.shieldWarning(PhosphorIconsStyle.bold)), findsOneWidget);
      expect(find.text('2 red flags caught'), findsOneWidget);

      // Recent scans list renders ProductTile widgets
      expect(find.byType(ProductTile), findsNWidgets(3));
      expect(find.text('Organic Olive Oil'), findsOneWidget);
      expect(find.text('Whole Grain Bread'), findsOneWidget);
      expect(find.text('Cola Soda'), findsOneWidget);
    });

    testWidgets('HomeScreen active pantry card displays 0 red flags caught and A+ grade when clean', (tester) async {
      final now = DateTime.now();
      final cleanScans = [
        ScanItem(
          productName: 'Fresh Blueberries',
          brand: 'Local Farm',
          barcode: '1111111111111',
          score100: 95,
          healthScore: 9.5,
          timestamp: now.subtract(const Duration(days: 1)),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            languageProvider.overrideWith((ref) => 'en'),
            storageProvider.overrideWith((ref) => FakeStorageService(cleanScans)),
          ],
          child: const MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      await tester.pump();

      expect(find.byKey(const Key('home_pantry_grade_badge')), findsOneWidget);
      expect(find.text('Grade A+'), findsOneWidget);
      expect(find.byKey(const Key('home_red_flags_caught')), findsOneWidget);
      expect(find.text('0 red flags caught'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('HomeScreen renders Arabic RTL active pantry card without overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final now = DateTime.now();
      final sampleScans = [
        ScanItem(
          productName: 'Olive Oil',
          score100: 85,
          healthScore: 8.5,
          timestamp: now.subtract(const Duration(days: 1)),
        ),
        ScanItem(
          productName: 'Bread',
          score100: 45,
          healthScore: 4.5,
          timestamp: now.subtract(const Duration(days: 2)),
        ),
        ScanItem(
          productName: 'Soda',
          score100: 15,
          healthScore: 1.5,
          timestamp: now.subtract(const Duration(days: 3)),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            languageProvider.overrideWith((ref) => 'ar'),
            storageProvider.overrideWith((ref) => FakeStorageService(sampleScans)),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: HomeScreen(),
            ),
          ),
        ),
      );

      await tester.pump();

      expect(find.byKey(const Key('home_pantry_active_card')), findsOneWidget);
      expect(find.byKey(const Key('home_pantry_grade_badge')), findsOneWidget);
      expect(find.text('التقدير D'), findsOneWidget);
      expect(find.byKey(const Key('home_red_flags_caught')), findsOneWidget);
      expect(find.text('تم رصد 2 تنبيهات'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('HomeScreen tip of the day can be dismissed', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            languageProvider.overrideWith((ref) => 'en'),
            storageProvider.overrideWith((ref) => FakeStorageService([])),
          ],
          child: const MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      await tester.pump();

      expect(find.byKey(const Key('home_tip_card')), findsOneWidget);

      // Tap dismiss (X) icon
      await tester.ensureVisible(find.byIcon(PhosphorIcons.x(PhosphorIconsStyle.bold)));
      await tester.tap(find.byIcon(PhosphorIcons.x(PhosphorIconsStyle.bold)));
      await tester.pump();

      // Tip card disappears
      expect(find.byKey(const Key('home_tip_card')), findsNothing);
    });
  });
}
