import 'dart:convert';

class ScanItem {
  final String productName;
  final String brand;
  final String barcode;
  final double healthScore; // Legacy 0..10 score
  final int score100; // Yuka 0..100 score
  final String verdict; // 'bad', 'poor', 'good', 'excellent'
  final String category; // 'food', 'beverage', 'cosmetic', 'other'
  final DateTime timestamp;
  final String imageUrl;
  final int caloriesPerServing;
  final int novaScore;
  bool isFavorite;
  final Map<String, dynamic>? aiResult;
  final bool isCosmetic;

  ScanItem({
    required this.productName,
    this.brand = '',
    this.barcode = '',
    double? healthScore,
    int? score100,
    this.verdict = '',
    this.category = 'food',
    required this.timestamp,
    this.imageUrl = '',
    this.caloriesPerServing = 0,
    this.novaScore = 4,
    this.isFavorite = false,
    this.aiResult,
    this.isCosmetic = false,
  })  : healthScore = healthScore ?? ((score100 ?? 50) / 10.0),
        score100 = score100 ?? ((healthScore ?? 5.0) * 10).round().clamp(0, 100);

  Map<String, dynamic> toJson() => {
        'productName': productName,
        'brand': brand,
        'barcode': barcode,
        'healthScore': healthScore,
        'score100': score100,
        'verdict': verdict,
        'category': category,
        'timestamp': timestamp.toIso8601String(),
        'imageUrl': imageUrl,
        'caloriesPerServing': caloriesPerServing,
        'novaScore': novaScore,
        'isFavorite': isFavorite,
        'isCosmetic': isCosmetic,
        'aiResult': aiResult != null ? jsonEncode(aiResult) : null,
      };

  factory ScanItem.fromJson(Map<dynamic, dynamic> json) {
    Map<String, dynamic>? parsedAiResult;
    if (json['aiResult'] != null) {
      if (json['aiResult'] is String) {
        try {
          parsedAiResult = Map<String, dynamic>.from(jsonDecode(json['aiResult']));
        } catch (_) {}
      } else if (json['aiResult'] is Map) {
        try {
          final encoded = jsonEncode(json['aiResult']);
          parsedAiResult = Map<String, dynamic>.from(jsonDecode(encoded));
        } catch (_) {}
      }
    }

    final rawHealthScore = (json['healthScore'] as num?)?.toDouble() ?? 5.0;
    final rawScore100 = (json['score100'] as num?)?.toInt() ??
        (rawHealthScore * 10).round().clamp(0, 100);

    final inferredCosmetic = (json['isCosmetic'] as bool?) ??
        (parsedAiResult != null &&
            (parsedAiResult['analysis_mode'] == 'cosmetic' ||
                parsedAiResult['skin_type_notes'] != null));

    final brandStr = json['brand']?.toString() ??
        parsedAiResult?['brand']?.toString() ??
        '';

    final barcodeStr = json['barcode']?.toString() ?? '';
    final verdictStr = json['verdict']?.toString() ?? '';
    final catStr = json['category']?.toString() ??
        (inferredCosmetic ? 'cosmetic' : 'food');

    return ScanItem(
      productName: json['productName'] ?? 'Unknown',
      brand: brandStr,
      barcode: barcodeStr,
      healthScore: rawHealthScore,
      score100: rawScore100,
      verdict: verdictStr,
      category: catStr,
      timestamp: DateTime.tryParse(json['timestamp'] ?? '') ?? DateTime.now(),
      imageUrl: json['imageUrl'] ?? '',
      caloriesPerServing: (json['caloriesPerServing'] as num?)?.toInt() ?? 0,
      novaScore: (json['novaScore'] as num?)?.toInt() ?? 4,
      isFavorite: json['isFavorite'] ?? false,
      aiResult: parsedAiResult,
      isCosmetic: inferredCosmetic,
    );
  }
}
