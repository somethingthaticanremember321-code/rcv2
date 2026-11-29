library;

enum Verdict { bad, poor, good, excellent }

enum Level { good, limited, moderate, bad } // dot color: green, yellow, orange, red

class FactRowData {
  final String id; // "sugar", "additives", etc.
  final String labelKey; // "row_sugar"
  final String descKey; // "desc_sugar_high"
  final String valueText; // "25 g", "3", "260 kcal"
  final Level level;
  final double? scalePosition; // 0.0 .. 1.0 for the detail bar
  final List<String> detailItems; // e.g. additive or ingredient names
  final double? value; // per 100 g numeric value
  final String? unit; // 'g', 'kcal', etc.

  const FactRowData({
    required this.id,
    required this.labelKey,
    required this.descKey,
    required this.valueText,
    required this.level,
    this.scalePosition,
    this.detailItems = const [],
    this.value,
    this.unit,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'label_key': labelKey,
        'desc_key': descKey,
        'value_text': valueText,
        'level': level.name,
        'scale_position': scalePosition,
        'detail_items': detailItems,
        'value': value,
        'unit': unit,
      };

  factory FactRowData.fromJson(Map<String, dynamic> json) => FactRowData(
        id: json['id']?.toString() ?? '',
        labelKey: json['label_key']?.toString() ?? '',
        descKey: json['desc_key']?.toString() ?? '',
        valueText: json['value_text']?.toString() ?? '',
        level: Level.values.firstWhere(
          (l) => l.name == json['level'],
          orElse: () => Level.moderate,
        ),
        scalePosition: (json['scale_position'] as num?)?.toDouble(),
        detailItems: (json['detail_items'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
        value: (json['value'] as num?)?.toDouble(),
        unit: json['unit']?.toString(),
      );
}

class Alternative {
  final String name;
  final String brand;
  final int score;
  final Verdict verdict;
  final String? imageUrl;
  final String? reasonKey;
  final String? reason;

  const Alternative({
    required this.name,
    this.brand = '',
    required this.score,
    this.verdict = Verdict.good,
    this.imageUrl,
    this.reasonKey,
    this.reason,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'brand': brand,
        'score': score,
        'verdict': verdict.name,
        'image_url': imageUrl,
        'reason_key': reasonKey,
        'reason': reason,
      };

  factory Alternative.fromJson(Map<String, dynamic> json) => Alternative(
        name: json['name']?.toString() ?? '',
        brand: json['brand']?.toString() ?? '',
        score: (json['score'] as num?)?.toInt() ?? 0,
        verdict: Verdict.values.firstWhere(
          (v) => v.name == json['verdict'],
          orElse: () => Verdict.good,
        ),
        imageUrl: json['image_url']?.toString(),
        reasonKey: json['reason_key']?.toString(),
        reason: json['reason']?.toString(),
      );
}

class ScoreBreakdown {
  final double nutrition; // of 60
  final double additives; // of 30
  final double processing; // of 10
  final int? cappedAt; // 49 / 74 / 24
  final String? capReasonKey; // 'cap_high_risk_additive', 'cap_sugary_drink'
  final Map<String, double> nutritionBadPoints; // energy/sugar/satFat/salt, 0..10 each
  final Map<String, double> nutritionGoodPoints; // fiber/protein, 0..5 each

  const ScoreBreakdown({
    required this.nutrition,
    required this.additives,
    required this.processing,
    this.cappedAt,
    this.capReasonKey,
    this.nutritionBadPoints = const {},
    this.nutritionGoodPoints = const {},
  });

  Map<String, dynamic> toJson() => {
        'nutrition': nutrition,
        'additives': additives,
        'processing': processing,
        'capped_at': cappedAt,
        'cap_reason_key': capReasonKey,
        'nutrition_bad_points': nutritionBadPoints,
        'nutrition_good_points': nutritionGoodPoints,
      };

  factory ScoreBreakdown.fromJson(Map<String, dynamic> json) => ScoreBreakdown(
        nutrition: (json['nutrition'] as num?)?.toDouble() ?? 0.0,
        additives: (json['additives'] as num?)?.toDouble() ?? 0.0,
        processing: (json['processing'] as num?)?.toDouble() ?? 0.0,
        cappedAt: (json['capped_at'] as num?)?.toInt(),
        capReasonKey: json['cap_reason_key']?.toString(),
        nutritionBadPoints: (json['nutrition_bad_points'] as Map<dynamic, dynamic>? ?? {})
            .map((k, v) => MapEntry(k.toString(), (v as num).toDouble())),
        nutritionGoodPoints: (json['nutrition_good_points'] as Map<dynamic, dynamic>? ?? {})
            .map((k, v) => MapEntry(k.toString(), (v as num).toDouble())),
      );
}

class ProductVerdict {
  final int score; // 0..100
  final Verdict verdict;
  final List<FactRowData> negatives;
  final List<FactRowData> positives;
  final String overview; // AI plain english, 1-2 sentences
  final String? roast; // AI roast, 1 sentence, optional
  final List<Alternative> alternatives;
  final bool hasEstimates;
  final int? cappedBy; // e.g. 49 if high risk additive capped score
  final String? servingSizeText; // e.g. "per serving (50g)" or "per 100g"
  final bool isCosmetic;
  final ScoreBreakdown? breakdown;
  final List<String> keyTakeaways;

  const ProductVerdict({
    required this.score,
    required this.verdict,
    this.negatives = const [],
    this.positives = const [],
    this.overview = '',
    this.roast,
    this.alternatives = const [],
    this.hasEstimates = false,
    this.cappedBy,
    this.servingSizeText,
    this.isCosmetic = false,
    this.breakdown,
    this.keyTakeaways = const [],
  });

  Map<String, dynamic> toJson() => {
        'score': score,
        'verdict': verdict.name,
        'negatives': negatives.map((n) => n.toJson()).toList(),
        'positives': positives.map((p) => p.toJson()).toList(),
        'overview': overview,
        'roast': roast,
        'alternatives': alternatives.map((a) => a.toJson()).toList(),
        'has_estimates': hasEstimates,
        'capped_by': cappedBy,
        'serving_size_text': servingSizeText,
        'is_cosmetic': isCosmetic,
        'breakdown': breakdown?.toJson(),
        'key_takeaways': keyTakeaways,
      };

  factory ProductVerdict.fromJson(Map<String, dynamic> json) => ProductVerdict(
        score: (json['score'] as num?)?.toInt() ?? 0,
        verdict: Verdict.values.firstWhere(
          (v) => v.name == json['verdict'],
          orElse: () => Verdict.poor,
        ),
        negatives: (json['negatives'] as List<dynamic>? ?? [])
            .map((e) => FactRowData.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        positives: (json['positives'] as List<dynamic>? ?? [])
            .map((e) => FactRowData.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        overview: json['overview']?.toString() ?? '',
        roast: json['roast']?.toString(),
        alternatives: (json['alternatives'] as List<dynamic>? ?? [])
            .map((e) => Alternative.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        hasEstimates: json['has_estimates'] == true,
        cappedBy: (json['capped_by'] as num?)?.toInt(),
        servingSizeText: json['serving_size_text']?.toString(),
        isCosmetic: json['is_cosmetic'] == true,
        breakdown: json['breakdown'] != null
            ? ScoreBreakdown.fromJson(Map<String, dynamic>.from(json['breakdown']))
            : null,
        keyTakeaways: (json['key_takeaways'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
      );
}
