import 'package:flutter_test/flutter_test.dart';
import 'package:yuck/models/scan_item.dart';

void main() {
  group('ScanItem', () {
    test('can be created with required fields', () {
      final item = ScanItem(
        productName: 'Apple',
        healthScore: 10.0,
        timestamp: DateTime(2023, 1, 1),
      );
      expect(item.productName, 'Apple');
      expect(item.healthScore, 10.0);
      expect(item.timestamp, DateTime(2023, 1, 1));
      expect(item.imageUrl, '');
      expect(item.caloriesPerServing, 0);
      expect(item.novaScore, 4);
      expect(item.isFavorite, false);
      expect(item.aiResult, null);
    });

    test('toJson produces valid JSON with all fields', () {
      final timestamp = DateTime(2023, 1, 1);
      final item = ScanItem(
        productName: 'Apple',
        healthScore: 10.0,
        timestamp: timestamp,
        imageUrl: 'url',
        caloriesPerServing: 100,
        novaScore: 1,
        isFavorite: true,
        aiResult: {'status': 'good'},
      );

      final json = item.toJson();
      expect(json['productName'], 'Apple');
      expect(json['healthScore'], 10.0);
      expect(json['timestamp'], timestamp.toIso8601String());
      expect(json['imageUrl'], 'url');
      expect(json['caloriesPerServing'], 100);
      expect(json['novaScore'], 1);
      expect(json['isFavorite'], true);
      expect(json['aiResult'], '{"status":"good"}');
    });

    test('fromJson correctly parses JSON back into a ScanItem', () {
      final timestamp = DateTime(2023, 1, 1);
      final json = {
        'productName': 'Apple',
        'healthScore': 10.0,
        'timestamp': timestamp.toIso8601String(),
        'imageUrl': 'url',
        'caloriesPerServing': 100,
        'novaScore': 1,
        'isFavorite': true,
        'aiResult': '{"status":"good"}',
      };

      final item = ScanItem.fromJson(json);
      expect(item.productName, 'Apple');
      expect(item.healthScore, 10.0);
      expect(item.timestamp, timestamp);
      expect(item.imageUrl, 'url');
      expect(item.caloriesPerServing, 100);
      expect(item.novaScore, 1);
      expect(item.isFavorite, true);
      expect(item.aiResult, {'status': 'good'});
    });

    test('fromJson handles null/missing fields gracefully (defaults)', () {
      final json = <String, dynamic>{};
      final item = ScanItem.fromJson(json);

      expect(item.productName, 'Unknown');
      expect(item.healthScore, 5.0);
      expect(item.imageUrl, '');
      expect(item.caloriesPerServing, 0);
      expect(item.novaScore, 4);
      expect(item.isFavorite, false);
      expect(item.aiResult, null);
      expect(item.timestamp, isNotNull);
    });

    test('fromJson handles aiResult as both String and Map', () {
      final jsonString = {
        'aiResult': '{"key":"value1"}',
      };
      final itemString = ScanItem.fromJson(jsonString);
      expect(itemString.aiResult, {'key': 'value1'});

      final jsonMap = {
        'aiResult': {'key': 'value2'},
      };
      final itemMap = ScanItem.fromJson(jsonMap);
      expect(itemMap.aiResult, {'key': 'value2'});
    });
  });
}
