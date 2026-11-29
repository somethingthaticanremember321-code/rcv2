library;

enum ProductCategory { food, beverage, cosmetic, other }

enum FactSource { database, label, aiEstimate }

class NutritionPer100 {
  final double? kcal;
  final double? carbsG;
  final double? sugarG;
  final double? fatG;
  final double? satFatG;
  final double? saltG;
  final double? fiberG;
  final double? proteinG;

  const NutritionPer100({
    this.kcal,
    this.carbsG,
    this.sugarG,
    this.fatG,
    this.satFatG,
    this.saltG,
    this.fiberG,
    this.proteinG,
  });

  Map<String, dynamic> toJson() => {
        'kcal': kcal,
        'carbs_g': carbsG,
        'sugar_g': sugarG,
        'fat_g': fatG,
        'sat_fat_g': satFatG,
        'salt_g': saltG,
        'fiber_g': fiberG,
        'protein_g': proteinG,
      };

  factory NutritionPer100.fromJson(Map<String, dynamic> json) => NutritionPer100(
        kcal: (json['kcal'] as num?)?.toDouble(),
        carbsG: (json['carbs_g'] as num?)?.toDouble(),
        sugarG: (json['sugar_g'] as num?)?.toDouble(),
        fatG: (json['fat_g'] as num?)?.toDouble(),
        satFatG: (json['sat_fat_g'] as num?)?.toDouble(),
        saltG: (json['salt_g'] as num?)?.toDouble(),
        fiberG: (json['fiber_g'] as num?)?.toDouble(),
        proteinG: (json['protein_g'] as num?)?.toDouble(),
      );
}

enum RiskLevel { none, limited, moderate, high }

class AdditiveFact {
  final String code; // e.g. "E250"
  final String name; // e.g. "Sodium nitrite"
  final RiskLevel risk; // none, limited, moderate, high

  const AdditiveFact({
    required this.code,
    required this.name,
    this.risk = RiskLevel.limited,
  });

  Map<String, dynamic> toJson() => {
        'code': code,
        'name': name,
        'risk': risk.name,
      };

  factory AdditiveFact.fromJson(Map<String, dynamic> json) => AdditiveFact(
        code: json['code']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        risk: RiskLevel.values.firstWhere(
          (r) => r.name == json['risk'],
          orElse: () => RiskLevel.limited,
        ),
      );
}

enum SkinConcern { hormones, irritant, pores, fragrance, helper }

class CosmeticIngredientFact {
  final String name;
  final RiskLevel risk;
  final Set<SkinConcern> concerns;

  const CosmeticIngredientFact({
    required this.name,
    this.risk = RiskLevel.none,
    this.concerns = const {},
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'risk': risk.name,
        'concerns': concerns.map((c) => c.name).toList(),
      };

  factory CosmeticIngredientFact.fromJson(Map<String, dynamic> json) {
    final rawConcerns = json['concerns'] as List<dynamic>? ?? [];
    return CosmeticIngredientFact(
      name: json['name']?.toString() ?? '',
      risk: RiskLevel.values.firstWhere(
        (r) => r.name == json['risk'],
        orElse: () => RiskLevel.none,
      ),
      concerns: rawConcerns
          .map((c) => SkinConcern.values.firstWhere(
                (sc) => sc.name == c.toString(),
                orElse: () => SkinConcern.helper,
              ))
          .toSet(),
    );
  }
}

class ProductFacts {
  final String name;
  final String brand;
  final String barcode;
  final String? imageUrl;
  final ProductCategory category;
  final NutritionPer100? nutrition;
  final double? servingSizeG;
  final List<AdditiveFact> additives;
  final List<CosmeticIngredientFact> cosmeticIngredients;
  final int? novaGroup;
  final bool isOrganic;
  final String ingredientsText;
  final Map<String, FactSource> sources;

  const ProductFacts({
    required this.name,
    this.brand = '',
    this.barcode = '',
    this.imageUrl,
    this.category = ProductCategory.food,
    this.nutrition,
    this.servingSizeG,
    this.additives = const [],
    this.cosmeticIngredients = const [],
    this.novaGroup,
    this.isOrganic = false,
    this.ingredientsText = '',
    this.sources = const {},
  });

  /// Indicates if this product has sparse or missing information from online databases
  bool get isDataIncomplete {
    if (category == ProductCategory.cosmetic) {
      return cosmeticIngredients.isEmpty && ingredientsText.trim().isEmpty;
    }
    final hasNutrition = nutrition != null &&
        (nutrition!.kcal != null || nutrition!.sugarG != null || nutrition!.fatG != null || nutrition!.proteinG != null);
    final hasIngredients = ingredientsText.trim().isNotEmpty || additives.isNotEmpty;

    if (novaGroup == 1 && hasNutrition) {
      return false;
    }

    return !hasNutrition || (!hasIngredients && novaGroup == null);
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'brand': brand,
        'barcode': barcode,
        'image_url': imageUrl,
        'category': category.name,
        'nutrition': nutrition?.toJson(),
        'serving_size_g': servingSizeG,
        'additives': additives.map((a) => a.toJson()).toList(),
        'cosmetic_ingredients': cosmeticIngredients.map((c) => c.toJson()).toList(),
        'nova_group': novaGroup,
        'is_organic': isOrganic,
        'ingredients_text': ingredientsText,
        'sources': sources.map((k, v) => MapEntry(k, v.name)),
      };

  factory ProductFacts.fromJson(Map<String, dynamic> json) => ProductFacts(
        name: json['name']?.toString() ?? '',
        brand: json['brand']?.toString() ?? '',
        barcode: json['barcode']?.toString() ?? '',
        imageUrl: json['image_url']?.toString(),
        category: ProductCategory.values.firstWhere(
          (c) => c.name == json['category'],
          orElse: () => ProductCategory.food,
        ),
        nutrition: json['nutrition'] != null
            ? NutritionPer100.fromJson(Map<String, dynamic>.from(json['nutrition']))
            : null,
        servingSizeG: (json['serving_size_g'] as num?)?.toDouble(),
        additives: (json['additives'] as List<dynamic>? ?? [])
            .map((a) => AdditiveFact.fromJson(Map<String, dynamic>.from(a)))
            .toList(),
        cosmeticIngredients: (json['cosmetic_ingredients'] as List<dynamic>? ?? [])
            .map((c) => CosmeticIngredientFact.fromJson(Map<String, dynamic>.from(c)))
            .toList(),
        novaGroup: (json['nova_group'] as num?)?.toInt(),
        isOrganic: json['is_organic'] == true,
        ingredientsText: json['ingredients_text']?.toString() ?? '',
        sources: (json['sources'] as Map<dynamic, dynamic>? ?? {}).map(
          (k, v) => MapEntry(
            k.toString(),
            FactSource.values.firstWhere(
              (s) => s.name == v,
              orElse: () => FactSource.database,
            ),
          ),
        ),
      );
}
