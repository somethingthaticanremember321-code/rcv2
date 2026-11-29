library;

import '../models/product_facts.dart';

class AdditiveDatabase {
  static const Map<String, RiskLevel> _riskMap = {
    // ── HIGH RISK ──
    'e249': RiskLevel.high,
    'e250': RiskLevel.high, // Sodium nitrite
    'e251': RiskLevel.high,
    'e252': RiskLevel.high, // Potassium nitrate
    'e320': RiskLevel.high, // BHA
    'e321': RiskLevel.high, // BHT
    'e171': RiskLevel.high, // Titanium dioxide
    'e102': RiskLevel.high, // Tartrazine / Yellow 5
    'e110': RiskLevel.high, // Sunset Yellow / Yellow 6
    'e129': RiskLevel.high, // Allura Red / Red 40
    'e123': RiskLevel.high, // Amaranth
    'e127': RiskLevel.high, // Erythrosine / Red 3
    'e924a': RiskLevel.high, // Potassium bromate
    'e927a': RiskLevel.high, // Azodicarbonamide

    // ── MODERATE RISK ──
    'e407': RiskLevel.moderate, // Carrageenan
    'e407a': RiskLevel.moderate, // Processed eucheuma seaweed
    'e433': RiskLevel.moderate, // Polysorbate 80
    'e466': RiskLevel.moderate, // Carboxymethylcellulose
    'e211': RiskLevel.moderate, // Sodium benzoate
    'e212': RiskLevel.moderate, // Potassium benzoate
    'e220': RiskLevel.moderate, // Sulphur dioxide
    'e221': RiskLevel.moderate, // Sodium sulphite
    'e222': RiskLevel.moderate,
    'e223': RiskLevel.moderate, // Sodium metabisulphite
    'e224': RiskLevel.moderate,
    'e951': RiskLevel.moderate, // Aspartame
    'e950': RiskLevel.moderate, // Acesulfame K
    'e952': RiskLevel.moderate, // Cyclamate
    'e954': RiskLevel.moderate, // Saccharin
    'e955': RiskLevel.moderate, // Sucralose
    'e621': RiskLevel.moderate, // Monosodium glutamate (MSG)
    'e133': RiskLevel.moderate, // Brilliant Blue
    'e132': RiskLevel.moderate, // Indigotine
    'e150c': RiskLevel.moderate, // Ammonia caramel
    'e150d': RiskLevel.moderate, // Sulphite ammonia caramel

    // ── LIMITED RISK ──
    'e322': RiskLevel.limited, // Lecithin
    'e412': RiskLevel.limited, // Guar gum
    'e415': RiskLevel.limited, // Xanthan gum
    'e410': RiskLevel.limited, // Locust bean gum
    'e440': RiskLevel.limited, // Pectin
    'e471': RiskLevel.limited, // Mono- and diglycerides of fatty acids
    'e476': RiskLevel.limited, // Polyglycerol polyricinoleate
    'e330': RiskLevel.limited, // Citric acid
    'e270': RiskLevel.limited, // Lactic acid
    'e296': RiskLevel.limited, // Malic acid
    'e300': RiskLevel.limited, // Ascorbic acid (Vitamin C)
    'e306': RiskLevel.limited, // Tocopherol (Vitamin E)
    'e500': RiskLevel.limited, // Sodium carbonates (Baking soda)
    'e503': RiskLevel.limited, // Ammonium carbonates
    'e200': RiskLevel.limited, // Sorbic acid
    'e202': RiskLevel.limited, // Potassium sorbate
    'e160a': RiskLevel.limited, // Carotenes
    'e162': RiskLevel.limited, // Beetroot red
    'e140': RiskLevel.limited, // Chlorophylls
  };

  static const Map<String, String> _nameMap = {
    'e250': 'Sodium nitrite',
    'e251': 'Sodium nitrate',
    'e252': 'Potassium nitrate',
    'e320': 'BHA',
    'e321': 'BHT',
    'e171': 'Titanium dioxide',
    'e102': 'Yellow 5 (Tartrazine)',
    'e110': 'Yellow 6 (Sunset Yellow)',
    'e129': 'Red 40 (Allura Red)',
    'e407': 'Carrageenan',
    'e433': 'Polysorbate 80',
    'e466': 'Carboxymethylcellulose',
    'e211': 'Sodium benzoate',
    'e223': 'Sodium metabisulphite',
    'e951': 'Aspartame',
    'e950': 'Acesulfame K',
    'e954': 'Saccharin',
    'e955': 'Sucralose',
    'e621': 'Monosodium glutamate',
    'e476': 'Polyglycerol polyricinoleate',
    'e322': 'Lecithin',
    'e330': 'Citric acid',
    'e415': 'Xanthan gum',
    'e471': 'Mono- and diglycerides of fatty acids',
  };

  static const Map<String, AdditiveMetadata> _metadataMap = {
    'e476': AdditiveMetadata(
      purposeKey: 'additive_e476_purpose',
      concernKey: 'additive_e476_concern',
      euStatusKey: 'additive_eu_permitted',
    ),
    'e171': AdditiveMetadata(
      purposeKey: 'additive_e171_purpose',
      concernKey: 'additive_e171_concern',
      euStatusKey: 'additive_eu_banned',
    ),
    'e322': AdditiveMetadata(
      purposeKey: 'additive_e322_purpose',
      concernKey: 'additive_e322_concern',
      euStatusKey: 'additive_eu_permitted',
    ),
    'e250': AdditiveMetadata(
      purposeKey: 'additive_e250_purpose',
      concernKey: 'additive_e250_concern',
      euStatusKey: 'additive_eu_restricted',
    ),
    'e251': AdditiveMetadata(
      purposeKey: 'additive_e251_purpose',
      concernKey: 'additive_e251_concern',
      euStatusKey: 'additive_eu_restricted',
    ),
    'e252': AdditiveMetadata(
      purposeKey: 'additive_e252_purpose',
      concernKey: 'additive_e252_concern',
      euStatusKey: 'additive_eu_restricted',
    ),
    'e320': AdditiveMetadata(
      purposeKey: 'additive_e320_purpose',
      concernKey: 'additive_e320_concern',
      euStatusKey: 'additive_eu_restricted',
    ),
    'e321': AdditiveMetadata(
      purposeKey: 'additive_e321_purpose',
      concernKey: 'additive_e321_concern',
      euStatusKey: 'additive_eu_restricted',
    ),
    'e102': AdditiveMetadata(
      purposeKey: 'additive_e102_purpose',
      concernKey: 'additive_e102_concern',
      euStatusKey: 'additive_eu_warning',
    ),
    'e110': AdditiveMetadata(
      purposeKey: 'additive_e110_purpose',
      concernKey: 'additive_e110_concern',
      euStatusKey: 'additive_eu_warning',
    ),
    'e129': AdditiveMetadata(
      purposeKey: 'additive_e129_purpose',
      concernKey: 'additive_e129_concern',
      euStatusKey: 'additive_eu_warning',
    ),
    'e407': AdditiveMetadata(
      purposeKey: 'additive_e407_purpose',
      concernKey: 'additive_e407_concern',
      euStatusKey: 'additive_eu_permitted',
    ),
    'e433': AdditiveMetadata(
      purposeKey: 'additive_e433_purpose',
      concernKey: 'additive_e433_concern',
      euStatusKey: 'additive_eu_permitted',
    ),
    'e466': AdditiveMetadata(
      purposeKey: 'additive_e466_purpose',
      concernKey: 'additive_e466_concern',
      euStatusKey: 'additive_eu_permitted',
    ),
    'e951': AdditiveMetadata(
      purposeKey: 'additive_e951_purpose',
      concernKey: 'additive_e951_concern',
      euStatusKey: 'additive_eu_restricted',
    ),
    'e950': AdditiveMetadata(
      purposeKey: 'additive_e950_purpose',
      concernKey: 'additive_e950_concern',
      euStatusKey: 'additive_eu_permitted',
    ),
    'e955': AdditiveMetadata(
      purposeKey: 'additive_e955_purpose',
      concernKey: 'additive_e955_concern',
      euStatusKey: 'additive_eu_permitted',
    ),
    'e621': AdditiveMetadata(
      purposeKey: 'additive_e621_purpose',
      concernKey: 'additive_e621_concern',
      euStatusKey: 'additive_eu_permitted',
    ),
    'e211': AdditiveMetadata(
      purposeKey: 'additive_e211_purpose',
      concernKey: 'additive_e211_concern',
      euStatusKey: 'additive_eu_restricted',
    ),
    'e330': AdditiveMetadata(
      purposeKey: 'additive_e330_purpose',
      concernKey: 'additive_e330_concern',
      euStatusKey: 'additive_eu_permitted',
    ),
    'e415': AdditiveMetadata(
      purposeKey: 'additive_e415_purpose',
      concernKey: 'additive_e415_concern',
      euStatusKey: 'additive_eu_permitted',
    ),
    'e471': AdditiveMetadata(
      purposeKey: 'additive_e471_purpose',
      concernKey: 'additive_e471_concern',
      euStatusKey: 'additive_eu_permitted',
    ),
  };

  static AdditiveMetadata? getMetadata(String rawCodeOrName) {
    final clean = rawCodeOrName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    if (_metadataMap.containsKey(clean)) {
      return _metadataMap[clean];
    }
    final lower = rawCodeOrName.toLowerCase();
    for (final entry in _nameMap.entries) {
      if (lower.contains(entry.value.toLowerCase())) {
        return _metadataMap[entry.key];
      }
    }
    return null;
  }

  static RiskLevel getRiskForCode(String rawCode) {
    final clean = rawCode.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    return _riskMap[clean] ?? RiskLevel.limited;
  }

  static String getNameForCode(String rawCode) {
    final clean = rawCode.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    return _nameMap[clean] ?? rawCode.toUpperCase();
  }

  static RiskLevel getRiskForName(String name) {
    final lower = name.toLowerCase().trim();
    if (lower.contains('sodium nitrite') ||
        lower.contains('potassium nitrate') ||
        lower.contains('bha') ||
        lower.contains('bht') ||
        lower.contains('titanium dioxide') ||
        lower.contains('red 40') ||
        lower.contains('yellow 5') ||
        lower.contains('yellow 6') ||
        lower.contains('allura red')) {
      return RiskLevel.high;
    }
    if (lower.contains('carrageenan') ||
        lower.contains('polysorbate 80') ||
        lower.contains('carboxymethyl') ||
        lower.contains('sodium benzoate') ||
        lower.contains('aspartame') ||
        lower.contains('acesulfame') ||
        lower.contains('sucralose') ||
        lower.contains('saccharin') ||
        lower.contains('msg') ||
        lower.contains('monosodium glutamate')) {
      return RiskLevel.moderate;
    }
    return RiskLevel.limited;
  }

  static RiskLevel evaluate(String text) {
    final lower = text.toLowerCase().trim();
    if (lower.startsWith('e') && RegExp(r'^e\d+').hasMatch(lower)) {
      return getRiskForCode(lower);
    }
    // Check if it matches known additive keywords
    for (final entry in _riskMap.keys) {
      if (lower.contains(entry)) return entry.isNotEmpty ? _riskMap[entry]! : RiskLevel.limited;
    }
    for (final entry in _nameMap.entries) {
      if (lower.contains(entry.value.toLowerCase())) {
        return getRiskForCode(entry.key);
      }
    }
    if (lower.contains('nitrite') ||
        lower.contains('nitrate') ||
        lower.contains('bha') ||
        lower.contains('bht') ||
        lower.contains('titanium dioxide') ||
        lower.contains('red 40') ||
        lower.contains('yellow 5') ||
        lower.contains('yellow 6')) {
      return RiskLevel.high;
    }
    if (lower.contains('benzoate') ||
        lower.contains('aspartame') ||
        lower.contains('sucralose') ||
        lower.contains('glutamate') ||
        lower.contains('polysorbate') ||
        lower.contains('carrageenan')) {
      return RiskLevel.moderate;
    }
    if (lower.contains('lecithin') ||
        lower.contains('citric acid') ||
        lower.contains('gum') ||
        lower.contains('pectin')) {
      return RiskLevel.limited;
    }
    return RiskLevel.none;
  }

  /// Extract all detected food additives from an ingredients string.
  static List<AdditiveFact> extractAdditives(String? ingredientsText) {
    if (ingredientsText == null || ingredientsText.trim().isEmpty) return const [];
    final text = ingredientsText.trim();
    final results = <AdditiveFact>[];
    final seenCodes = <String>{};
    final seenNames = <String>{};

    // 1. Direct regex match for E-numbers (e.g., E322, E476, E-330, e 500)
    final eRegex = RegExp(r'\b[eE][\s\-]*(?:[1-9]\d{2,3}[a-zA-Z]?)\b');
    for (final match in eRegex.allMatches(text)) {
      final raw = match.group(0)!;
      final code = 'E${raw.replaceAll(RegExp(r'[^0-9a-zA-Z]'), '').substring(1).toUpperCase()}';
      if (seenCodes.add(code)) {
        final risk = getRiskForCode(code);
        final name = getNameForCode(code);
        results.add(AdditiveFact(code: code, name: name, risk: risk));
      }
    }

    // 2. Tokenize by separators to match additive names
    final parts = text.split(RegExp(r'[,;•\(\)\[\]\n]'));
    for (final rawPart in parts) {
      final part = rawPart.trim();
      if (part.isEmpty) continue;
      final risk = evaluate(part);
      if (risk != RiskLevel.none) {
        final lower = part.toLowerCase();
        if (seenNames.add(lower)) {
          // If already captured by code, avoid duplicate
          final hasCodeMatch = results.any((a) =>
              a.name.toLowerCase().contains(lower) || lower.contains(a.name.toLowerCase()));
          if (!hasCodeMatch) {
            results.add(AdditiveFact(code: '', name: part, risk: risk));
          }
        }
      }
    }

    return results;
  }
}

class AdditiveMetadata {
  final String purposeKey;
  final String concernKey;
  final String euStatusKey;

  const AdditiveMetadata({
    required this.purposeKey,
    required this.concernKey,
    required this.euStatusKey,
  });
}


