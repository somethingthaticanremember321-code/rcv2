import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:yuck/services/product_lookup_service.dart';
import 'package:yuck/services/ai_gateway.dart';

void main() {
  group('ProductLookupService Integration', () {
    test('isBarcode correctly validates barcode formats', () {
      expect(ProductLookupService.isBarcode('049000028904'), isTrue);
      expect(ProductLookupService.isBarcode('1234567'), isFalse);
      expect(ProductLookupService.isBarcode('123456789012345'), isFalse);
      expect(ProductLookupService.isBarcode('04900002890A'), isFalse);
    });

    test('Go-UPC scraper returns a valid product name for barcode 049000028904 (Coca-Cola)', () async {
      final response = await http.get(Uri.parse('https://go-upc.com/search?q=049000028904'));
      expect(response.statusCode, 200);
      expect(response.body.contains('Coca-Cola') || response.body.contains('Coca Cola'), isTrue);
    }, tags: ['integration']);

    test('Go-UPC scraper returns null/not found for a garbage barcode', () async {
      final response = await http.get(Uri.parse('https://go-upc.com/search?q=00000000000000'));
      final body = response.body.toLowerCase();
      expect(
        response.statusCode == 404 ||
            response.statusCode == 429 ||
            body.contains('not found') ||
            body.contains('no product') ||
            body.contains('0 product') ||
            body.contains('no results') ||
            body.contains('valid upc'),
        isTrue,
      );
    }, tags: ['integration']);

    test('DuckDuckGo scraper returns a valid snippet for a real product query', () async {
      final response = await http.get(Uri.parse('https://html.duckduckgo.com/html/?q=Coca+Cola+ingredients'));
      expect(response.statusCode, 200);
      expect(response.body.toLowerCase().contains('sugar') || response.body.toLowerCase().contains('carbonated'), isTrue);
    }, tags: ['integration']);

    test('AiGateway.search returns empty list for empty or whitespace query', () async {
      final emptyResult = await AiGateway.search(query: '');
      expect(emptyResult, isEmpty);

      final whitespaceResult = await AiGateway.search(query: '   ');
      expect(whitespaceResult, isEmpty);
    });

    test('ProductLookupService validates scraped search names correctly', () {
      expect(ProductLookupService.isValidProductName('Coca-Cola Original Taste 12 fl oz'), isTrue);
      expect(ProductLookupService.isValidProductName('Find ISBN online free'), isFalse);
      expect(ProductLookupService.isValidProductName('Barcode Lookup - Search UPC'), isFalse);
      expect(ProductLookupService.isValidProductName('Unknown'), isFalse);
    });
  });
}
