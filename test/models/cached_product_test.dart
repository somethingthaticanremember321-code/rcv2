import 'package:flutter_test/flutter_test.dart';

class CachedProduct {
  final String barcode;
  final String name;
  final int timestampMs;

  CachedProduct({required this.barcode, required this.name, required this.timestampMs});

  bool get isExpired {
    final now = DateTime.now().millisecondsSinceEpoch;
    final ageMs = now - timestampMs;
    final thirtyDaysMs = 30 * 24 * 60 * 60 * 1000;
    return ageMs > thirtyDaysMs;
  }
}

void main() {
  group('CachedProduct (Mocked)', () {
    test('A product created now is NOT expired', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final product = CachedProduct(barcode: '123', name: 'Test', timestampMs: now);
      expect(product.isExpired, isFalse);
    });

    test('A product created 31 days ago IS expired', () {
      final thirtyOneDaysAgo = DateTime.now().subtract(const Duration(days: 31)).millisecondsSinceEpoch;
      final product = CachedProduct(barcode: '123', name: 'Test', timestampMs: thirtyOneDaysAgo);
      expect(product.isExpired, isTrue);
    });

    test('A product created 29 days ago is NOT expired', () {
      final twentyNineDaysAgo = DateTime.now().subtract(const Duration(days: 29)).millisecondsSinceEpoch;
      final product = CachedProduct(barcode: '123', name: 'Test', timestampMs: twentyNineDaysAgo);
      expect(product.isExpired, isFalse);
    });
  });
}
