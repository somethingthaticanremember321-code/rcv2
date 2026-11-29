library;

import '../models/product_facts.dart';
import '../models/product_verdict.dart';

/// Adapts legacy v1 AI JSON dictionaries (from existing user scan histories)
/// into the modern clean [ProductVerdict] and [ProductFacts] data models.
class LegacyVerdictAdapter {
  /// Converts a legacy v1 json map into [ProductVerdict]
  static ProductVerdict fromV1(Map<String, dynamic>? json, {int? legacyScore100}) {
    final map = json ?? const <String, dynamic>{};

    // Schema 2 direct deserialization
    if (map['schema'] == 2 && map['verdict'] is Map) {
      try {
        return ProductVerdict.fromJson(Map<String, dynamic>.from(map['verdict']));
      } catch (_) {}
    }

    // 1. Compute 0..100 score
    int score = legacyScore100 ?? 50;
    if (map.containsKey('health_rating')) {
      final hr = map['health_rating'];
      if (hr is num) {
        score = (hr * 10).round().clamp(0, 100);
      }
    } else if (map.containsKey('healthScore')) {
      final hs = map['healthScore'];
      if (hs is num) {
        score = (hs * 10).round().clamp(0, 100);
      }
    }

    // 2. Verdict enum
    Verdict verdict;
    if (score >= 75) {
      verdict = Verdict.excellent;
    } else if (score >= 50) {
      verdict = Verdict.good;
    } else if (score >= 25) {
      verdict = Verdict.poor;
    } else {
      verdict = Verdict.bad;
    }

    // 3. Negatives from red_flags
    final negatives = <FactRowData>[];
    if (map['red_flags'] is List) {
      for (final flag in map['red_flags']) {
        final flagStr = flag.toString().trim();
        if (flagStr.isEmpty) continue;
        negatives.add(
          FactRowData(
            id: _mapFlagToId(flagStr),
            labelKey: _mapFlagToLabelKey(flagStr),
            descKey: 'desc_flag_warning',
            valueText: flagStr,
            level: Level.bad,
            scalePosition: 0.8,
          ),
        );
      }
    }

    // 4. Positives from positive_aspects or safe ingredients
    final positives = <FactRowData>[];
    if (map['positive_aspects'] is List) {
      for (final pos in map['positive_aspects']) {
        final posStr = pos.toString().trim();
        if (posStr.isEmpty) continue;
        positives.add(
          FactRowData(
            id: 'positive',
            labelKey: 'row_ingredient_safe',
            descKey: 'desc_ingredient_safe',
            valueText: posStr,
            level: Level.good,
            scalePosition: 0.2,
          ),
        );
      }
    }

    // 5. Overview from plain_english_breakdown or health_summary
    String overview = '';
    if (map['plain_english_breakdown'] is String && (map['plain_english_breakdown'] as String).isNotEmpty) {
      overview = map['plain_english_breakdown'] as String;
    } else if (map['health_summary'] is String) {
      overview = map['health_summary'] as String;
    }

    // 6. Roast from brutal_roast
    String? roast;
    if (map['brutal_roast'] is String && (map['brutal_roast'] as String).isNotEmpty) {
      roast = map['brutal_roast'] as String;
    } else if (map['roast'] is String) {
      roast = map['roast'] as String;
    }

    // 7. Alternatives from better_alternatives
    final alternatives = <Alternative>[];
    if (map['better_alternatives'] is List) {
      for (final alt in map['better_alternatives']) {
        if (alt is Map) {
          final altName = alt['name']?.toString() ?? '';
          if (altName.isEmpty) continue;
          alternatives.add(
            Alternative(
              name: altName,
              brand: alt['brand']?.toString() ?? '',
              score: (alt['score'] is num) ? (alt['score'] as num).toInt() : 0,
              verdict: Verdict.good,
              reasonKey: alt['reason']?.toString(),
            ),
          );
        } else if (alt is String && alt.isNotEmpty) {
          alternatives.add(
            Alternative(
              name: alt,
              score: 0,
              verdict: Verdict.good,
            ),
          );
        }
      }
    }

    final isCosmetic = map['is_cosmetic'] == true || map['product_type'] == 'cosmetic';

    return ProductVerdict(
      score: score,
      verdict: verdict,
      negatives: negatives,
      positives: positives,
      overview: overview,
      roast: roast,
      alternatives: alternatives,
      hasEstimates: true,
      isCosmetic: isCosmetic,
    );
  }

  /// Builds a compatible [ProductFacts] from legacy json and ScanItem fields
  static ProductFacts factsFromV1({
    required String name,
    String brand = '',
    String barcode = '',
    String? imageUrl,
    Map<String, dynamic>? json,
  }) {
    final map = json ?? const <String, dynamic>{};

    // Schema 2 direct deserialization
    if (map['schema'] == 2 && map['facts'] is Map) {
      try {
        return ProductFacts.fromJson(Map<String, dynamic>.from(map['facts']));
      } catch (_) {}
    }

    final isCosmetic = map['is_cosmetic'] == true || map['product_type'] == 'cosmetic';
    return ProductFacts(
      name: name,
      brand: brand,
      barcode: barcode,
      imageUrl: imageUrl,
      category: isCosmetic ? ProductCategory.cosmetic : ProductCategory.food,
      additives: const [],
      cosmeticIngredients: const [],
      sources: const {},
    );
  }

  static String _mapFlagToId(String text) {
    final l = text.toLowerCase();
    if (l.contains('sugar')) return 'sugar';
    if (l.contains('fat') || l.contains('oil')) return 'sat_fat';
    if (l.contains('salt') || l.contains('sodium')) return 'salt';
    if (l.contains('calorie')) return 'calories';
    if (l.contains('additive') || l.contains('preservative')) return 'additives';
    if (l.contains('paraben') || l.contains('hormone')) return 'hormones';
    if (l.contains('fragrance') || l.contains('parfum')) return 'fragrance';
    if (l.contains('pore') || l.contains('comedogenic')) return 'pores';
    return 'ingredient_concern';
  }

  static String _mapFlagToLabelKey(String text) {
    final id = _mapFlagToId(text);
    switch (id) {
      case 'sugar':
        return 'row_sugar';
      case 'sat_fat':
        return 'row_sat_fat';
      case 'salt':
        return 'row_salt';
      case 'calories':
        return 'row_calories';
      case 'additives':
        return 'row_additives';
      case 'hormones':
        return 'row_hormones';
      case 'fragrance':
        return 'row_fragrance';
      case 'pores':
        return 'row_pores';
      default:
        return 'row_ingredient_concern';
    }
  }
}
