import 'package:flutter_test/flutter_test.dart';
import 'package:yuck/data/verified_swaps_database.dart';

void main() {
  group('VerifiedSwapsDatabase Integrity Tests', () {
    test('Soda query (Coca Cola, Coke, Pepsi) returns verified prebiotic/clean alternatives', () {
      final swaps = VerifiedSwapsDatabase.findSwapsFor('Coca Cola Classic 330ml');
      expect(swaps.isNotEmpty, isTrue);
      expect(swaps.any((s) => s.brand == 'Spindrift'), isTrue);
      expect(swaps.any((s) => s.brand == 'Olipop'), isTrue);
      expect(swaps.any((s) => s.brand == 'Poppi'), isTrue);

      for (final s in swaps) {
        expect(s.score, greaterThanOrEqualTo(80));
        expect(s.reason.isNotEmpty, isTrue);
        expect(s.cleanHighlights.isNotEmpty, isTrue);
      }
    });

    test('Chocolate query (Nestle KitKat, Snickers) returns clean verified chocolate swaps', () {
      final swaps = VerifiedSwapsDatabase.findSwapsFor('KitKat Milk Chocolate Crisp Wafers');
      expect(swaps.isNotEmpty, isTrue);
      expect(swaps.any((s) => s.brand == 'Hu Kitchen'), isTrue);
      expect(swaps.any((s) => s.brand == 'Alter Eco'), isTrue);
      expect(swaps.any((s) => s.brand == 'Unreal'), isTrue);

      for (final s in swaps) {
        expect(s.score, greaterThanOrEqualTo(85));
        expect(s.cleanHighlights.length, greaterThanOrEqualTo(2));
      }
    });

    test('Peanut butter query (Jif, Skippy) returns 1-2 ingredient verified nut butters', () {
      final swaps = VerifiedSwapsDatabase.findSwapsFor('Skippy Creamy Peanut Butter');
      expect(swaps.isNotEmpty, isTrue);
      expect(swaps.any((s) => s.brand.contains("Laura Scudder")), isTrue);
      expect(swaps.any((s) => s.brand.contains("Crazy Richard")), isTrue);
    });

    test('All items in verified catalog have valid scores, brands, and highlight points', () {
      for (final item in VerifiedSwapsDatabase.allSwaps) {
        expect(item.name.isNotEmpty, isTrue);
        expect(item.brand.isNotEmpty, isTrue);
        expect(item.score, inInclusiveRange(80, 100));
        expect(item.reason.isNotEmpty, isTrue);
        expect(item.cleanHighlights.isNotEmpty, isTrue);
      }
    });
  });
}
