import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yuck/models/scan_item.dart';
import 'package:yuck/providers/user_provider.dart';
import 'package:yuck/screens/swaps_screen.dart';
import 'package:yuck/services/storage_service.dart';
import 'package:yuck/screens/product_sheet.dart';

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
  void toggleFavorite(int index) {}

  @override
  void removeScan(int index) {}

  @override
  void clearAll() {
    state = [];
  }

  @override
  List<ScanItem> get favorites => state.where((e) => e.isFavorite).toList();

  double get averageScore => 0.0;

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
  group('Phase 9: SwapsScreen Tests', () {
    testWidgets('SwapsScreen shows empty state and handles onNavigateScan callback', (tester) async {
      bool scanNavigated = false;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            languageProvider.overrideWith((ref) => 'en'),
            storageProvider.overrideWith((ref) => FakeStorageService([])),
          ],
          child: MaterialApp(
            home: SwapsScreen(
              onNavigateScan: () {
                scanNavigated = true;
              },
            ),
          ),
        ),
      );

      await tester.pump();

      // Verify empty state texts
      expect(find.text('No swaps yet'), findsOneWidget);
      expect(find.text("Scan products and we'll collect better options here."), findsOneWidget);
      expect(find.text('Scan a product'), findsOneWidget);

      // Tap scan CTA button
      await tester.tap(find.text('Scan a product'));
      await tester.pump();

      expect(scanNavigated, isTrue);
    });

    testWidgets('SwapsScreen displays swap pairs when scans contain alternatives', (tester) async {
      final itemWithAlternatives = ScanItem(
        barcode: '1111111111',
        productName: 'Junk Chips',
        brand: 'Bad Foods',
        imageUrl: '',
        score100: 25,
        verdict: 'Bad',
        timestamp: DateTime.now(),
        category: 'food',
        aiResult: {
          'summary': 'High in saturated fat and sodium.',
          'better_alternatives': [
            {
              'name': 'Baked Clean Chips',
              'brand': 'Healthy Snacks',
              'score': 85,
              'reason': '80% less saturated fat, air baked',
            }
          ]
        },
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            languageProvider.overrideWith((ref) => 'en'),
            userPlanProvider.overrideWith((ref) => UserPlan.pro),
            storageProvider.overrideWith((ref) => FakeStorageService([itemWithAlternatives])),
          ],
          child: const MaterialApp(
            home: SwapsScreen(),
          ),
        ),
      );

      await tester.pump();

      // Original product and alternative product names should appear
      expect(find.textContaining('Junk Chips'), findsOneWidget);
      expect(find.text('Baked Clean Chips'), findsOneWidget);
      expect(find.text('Healthy Snacks'), findsOneWidget);
      expect(find.textContaining('85'), findsOneWidget);

      // Tap on the alternative tile to open ProductSheet
      await tester.tap(find.text('Baked Clean Chips'));
      await tester.pumpAndSettle();

      expect(find.byType(ProductSheet), findsOneWidget);
    });
  });
}
