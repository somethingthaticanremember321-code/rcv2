/// ai_service.dart — AI analysis using DeepSeek
///
/// Replaces the old local model and Gemini API with DeepSeek V4.
/// Keeps the same output JSON structure for backward compatibility with
/// ScanResultsScreen and ScoringService.
library;

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:hive_flutter/hive_flutter.dart';
import '../models/product_facts.dart';
import '../models/product_verdict.dart';
import '../data/additive_risk.dart';
import '../data/cosmetic_risk.dart';
import 'product_lookup_service.dart';
import 'scoring_service.dart';
import 'ai_gateway.dart';
import '../data/verified_swaps_database.dart';

class AIService {
  static final Map<String, Map<String, dynamic>> _cache = {};
  static int requestCount = 0;
  static bool _isModelReady = true;

  // ── Rate limit (daily) — kept for future monetization but not enforced ──


  /// Check if the model is ready.
  static bool get isModelReady => _isModelReady;

  /// Initialize the AI service (cloud API).
  static Future<void> initializeModel() async {
    _isModelReady = true;
  }

  /// Returns the daily scan limit for a given plan (display only — gate is monthly via UsageService).
  static int _getDailyLimit(String userPlan) {
    switch (userPlan) {
      case 'yearly':
        return 999999;
      case 'pro':
        return 999999;
      default:
        return 999999; // No daily cap; monthly cap handled by UsageService
    }
  }

  /// Returns the number of scans remaining today for the given plan.
  static int getRemainingScans(String userPlan) {
    if (userPlan == 'yearly') return -1;

    final box = Hive.box('settings');
    final today = DateTime.now().toIso8601String().split('T')[0];
    final savedDate = box.get('rate_limit_date', defaultValue: '');
    int usage = box.get('rate_limit_usage', defaultValue: 0);

    if (savedDate != today) {
      usage = 0;
    }

    final limit = _getDailyLimit(userPlan);
    return (limit - usage).clamp(0, limit);
  }

  static bool _checkRateLimit({String userPlan = 'free'}) {
    if (userPlan == 'yearly' || userPlan == 'pro') return true;

    final box = Hive.box('settings');
    final today = DateTime.now().toIso8601String().split('T')[0];
    final savedDate = box.get('rate_limit_date', defaultValue: '');
    int usage = box.get('rate_limit_usage', defaultValue: 0);

    if (savedDate != today) {
      usage = 0;
      box.put('rate_limit_date', today);
    }

    final limit = _getDailyLimit(userPlan);
    if (usage >= limit) {
      return false;
    }

    box.put('rate_limit_usage', usage + 1);
    return true;
  }

  /// Helper to verify that a candidate product name from a fuzzy search actually matches the user's query
  /// so we never inject a completely different product into the AI prompt.
  static bool _isSameProduct(String query, String candidateName, String candidateBrand) {
    final cleanQuery = query.toLowerCase().replaceAll(RegExp(r'[^a-z0-9\s]'), ' ').trim();
    final combinedCandidate = '$candidateBrand $candidateName'
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .trim();
    if (cleanQuery.isEmpty || combinedCandidate.isEmpty) return false;

    final stopWords = {'the', 'and', 'for', 'with', 'ml', 'oz', 'g', 'fl', 'pack', 'of', 'in', 'by'};
    final queryTokens = cleanQuery
        .split(RegExp(r'\s+'))
        .where((t) => t.length >= 2 && !stopWords.contains(t))
        .toList();
    if (queryTokens.isEmpty) return false;

    final candidateTokens = combinedCandidate.split(RegExp(r'\s+')).toSet();
    int matched = 0;
    for (final token in queryTokens) {
      if (candidateTokens.contains(token) || combinedCandidate.contains(token)) {
        matched++;
      }
    }
    // Require at least 75% of the query's meaningful words (and the first word/brand) to match
    final firstTokenMatches = candidateTokens.contains(queryTokens.first) ||
        combinedCandidate.contains(queryTokens.first);
    return firstTokenMatches && (matched / queryTokens.length) >= 0.75;
  }

  /// Search Open Beauty / Products / Food Facts directly, strictly verifying product match.
  static Future<String?> _searchOpenFacts(String query, bool isCosmetic) async {
    final endpoints = isCosmetic
        ? const [
            'https://world.openbeautyfacts.org/cgi/search.pl',
            'https://world.openproductsfacts.org/cgi/search.pl',
            'https://world.openfoodfacts.org/cgi/search.pl',
          ]
        : const [
            'https://world.openfoodfacts.org/cgi/search.pl',
          ];

    for (final baseUrl in endpoints) {
      try {
        final uri = Uri.parse(
          '$baseUrl?search_terms=${Uri.encodeComponent(query)}&search_simple=1&action=process&json=1&page_size=5',
        );
        final response = await http.get(uri).timeout(const Duration(seconds: 5));

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data['products'] != null && (data['products'] as List).isNotEmpty) {
            for (final product in (data['products'] as List)) {
              final candidateName = (product['product_name_en'] ?? product['product_name'] ?? '').toString().trim();
              final candidateBrand = (product['brands'] ?? '').toString().trim();
              if (!_isSameProduct(query, candidateName, candidateBrand)) {
                continue;
              }
              final ingredients = (product['ingredients_text_en'] ??
                      product['ingredients_text'] ??
                      product['ingredients_text_with_allergens'] ??
                      '')
                  .toString()
                  .trim();
              if (ingredients.isNotEmpty) {
                return "[Verified Ingredients for $query]\nIngredients: $ingredients";
              }
            }
          }
        }
      } catch (e) {
        debugPrint('AIService: OpenFacts search failed ($baseUrl): $e');
      }
    }
    return null;
  }

  /// Search live web data using DeepSeek Search API for exact ingredients & nutrition facts.
  static Future<String?> _searchDeepSeekWeb(String query, bool isCosmetic) async {
    final queryModifiers = isCosmetic
        ? 'cosmetics ingredients INCI list'
        : 'nutrition facts ingredients list';
    try {
      final results = await AiGateway.search(
        query: '$query $queryModifiers',
        count: 4,
        timeout: const Duration(seconds: 6),
      );
      if (results.isNotEmpty) {
        final snippets = <String>[];
        for (final r in results) {
          final summary = (r['summary'] ?? r['snippet'] ?? '').toString().trim();
          if (summary.isNotEmpty) {
            snippets.add(summary);
          }
        }
        if (snippets.isNotEmpty) {
          return "[DeepSeek Web Search Data for $query]\n${snippets.take(3).join("\n---\n")}";
        }
      }
    } catch (e) {
      debugPrint('AIService: DeepSeek web search failed: $e');
    }
    return null;
  }

  /// Search DuckDuckGo for exact product ingredients while filtering out comparison/versus pages.
  static Future<String?> _searchDuckDuckGo(String query, bool isCosmetic) async {
    final queryModifiers = isCosmetic
        ? 'exact INCI ingredients list'
        : 'exact ingredients list';
    try {
      final response = await http.get(
        Uri.parse(
          'https://html.duckduckgo.com/html/?q=${Uri.encodeComponent("\"$query\" $queryModifiers")}',
        ),
        headers: {
          'User-Agent':
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
        },
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final html = response.body;
        final snippetMatches =
            RegExp(r'<a class="result__snippet[^>]*>(.*?)</a>', dotAll: true)
                .allMatches(html);
        if (snippetMatches.isNotEmpty) {
          final queryWords = query
              .toLowerCase()
              .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
              .split(RegExp(r'\s+'))
              .where((w) => w.length >= 3)
              .toList();
          final filteredSnippets = <String>[];
          for (final m in snippetMatches) {
            final text = m
                .group(1)!
                .replaceAll(RegExp(r'<[^>]*>'), ' ')
                .replaceAll('&amp;', '&')
                .replaceAll('&quot;', '"')
                .replaceAll('&#39;', "'")
                .replaceAll(RegExp(r'\s+'), ' ')
                .trim();
            final lower = text.toLowerCase();
            // Reject snippets that are product comparisons ("vs", "versus", "compared to")
            if (lower.contains(' vs ') ||
                lower.contains(' versus ') ||
                lower.contains('compared to') ||
                lower.contains('comparison') ||
                lower.contains('dupe for') ||
                lower.contains('alternatives to')) {
              continue;
            }
            // Require the snippet to actually mention the queried product's primary words
            if (queryWords.isNotEmpty && !lower.contains(queryWords.first)) {
              continue;
            }
            filteredSnippets.add(text);
            if (filteredSnippets.length >= 3) break;
          }
          if (filteredSnippets.isNotEmpty) {
            return "[Web Ingredient Snippets for $query ONLY]\n${filteredSnippets.join("\n")}";
          }
        }
      }
    } catch (e) {
      debugPrint('AIService: DuckDuckGo search failed: $e');
    }
    return null;
  }

  /// Get a random AI mood for the roast (preserves the original personality).
  /// Get a concise AI mood/persona for the roast (1 sentence / 20 words max).
  static String _getAIMood({bool isCosmetic = false}) {
    final box = Hive.box('settings');
    final customMood = box.get('aiPersonality', defaultValue: 'Brutal Honest');

    if (customMood == 'Disappointed Trainer') {
      return isCosmetic
          ? "Sarcastic disappointed celebrity esthetician. Witty 1 sentence roast."
          : "Sarcastic disappointed fitness trainer. Witty 1 sentence roast.";
    } else if (customMood == 'Sarcastic Gen-Z') {
      return "Sarcastic Gen-Z cynical critique with emojis (💀 or 😭). Witty 1 sentence roast.";
    } else if (customMood == 'Brutal Honest') {
      return "Brutally honest, blunt, dry wit. Witty 1 sentence roast.";
    } else {
      return "Persona: [$customMood]. Witty 1 sentence roast.";
    }
  }

  static String _languageName(String code) {
    switch (code) {
      case 'es':
        return 'Spanish';
      case 'ar':
        return 'Arabic';
      case 'tr':
        return 'Turkish';
      default:
        return 'English';
    }
  }

  /// Single unified prompt builder for Food, Beverage, and Cosmetic products (v2 JSON contract).
  static String _buildProductPrompt(
    String productName, {
    String? verifiedIngredients,
    String? brand,
    String healthGoal = 'General Health',
    String aiMood = 'Brutal Honest',
    String language = 'en',
  }) {
    final targetLang = _languageName(language);
    final cappedIngredients =
        (verifiedIngredients != null && verifiedIngredients.length > 3000)
            ? '${verifiedIngredients.substring(0, 3000)}...'
            : verifiedIngredients;
    return '''You are an elite product safety and functional nutrition expert. Your analysis must be authoritative, objective, transparent, and direct.

TARGET PRODUCT: "$productName"
BRAND (if known): "${brand ?? ''}"
USER HEALTH GOAL: "$healthGoal"
${cappedIngredients != null && cappedIngredients.isNotEmpty ? "VERIFIED INGREDIENTS:\n$cappedIngredients" : "NO VERIFIED INGREDIENTS PROVIDED. Use your verified knowledge of this exact product."}

CRITICAL RULES IN EXACT ORDER:
1. STEP 1 - CLASSIFY BY NAME:
   Look at the product name first.
   - If it is something applied to skin, hair, lips, body or nails (cream, lotion, serum, cleanser, shampoo, soap, makeup, sunscreen, deodorant, perfume, etc.), set "product_type" to "cosmetic" EVEN IF it contains food words like honey, oat, almond, milk, or avocado.
   - If it is a drink (water, juice, soda, tea, coffee), set "product_type" to "beverage".
   - If it is food to eat, set "product_type" to "food".
2. SINGLE PRODUCT RULE:
   Talk ONLY about "$productName". NEVER compare it to, mention, or describe any other brand or product inside "overview" or "roast". Cleaner swaps belong ONLY in the "alternatives" list.
3. KNOWN DATA RULE:
   If verified ingredients or nutrition are provided above, use them exactly. Only estimate missing values, and set "nutrition_is_estimate": true if any values are estimated.
4. IN-DEPTH EDITORIAL ANALYSIS (ONE COHESIVE BLOCK):
   Write "overview" in $targetLang as one comprehensive, in-depth analytical paragraph (100 to 160 words). Review the product's actual macronutrients, NOVA processing level, refined seed oils, and chemical additives. Directly evaluate whether this product is good or bad for the user's specific health goal ("$healthGoal") or general metabolic health. Explain clearly how it impacts blood sugar spikes, insulin, gut health, inflammation, or satiety. Keep it in one continuous, cohesive block of text.
5. ROAST:
   Write "roast" as ONE short witty line, maximum 20 words, about this product only. Persona: $aiMood. If the product is very clean, write a compliment instead.
6. NO MEDICAL CLAIMS:
   Never say a product cures or directly causes a disease. Use "may increase risk", "may spike glucose", or "best limited".
7. KEY TAKEAWAYS:
   Provide "key_takeaways" as an array of 2 to 3 short phrases (maximum 10 words each) in $targetLang summarizing key facts (e.g. "High in refined seed oils", "Spikes blood sugar rapidly", "Contains 2 emulsifiers").
8. ZERO-FABRICATION SWAPS RULE:
   In "alternatives", ONLY recommend real, commercially available clean-label products from established brands (e.g., Siete, Spindrift, Hu Kitchen, Simple Mills, Laura Scudder's, Poppi, Olipop, Chosen Foods) or a whole-food swap. NEVER invent fictional product or brand names.
9. JSON ONLY:
   Respond ONLY with raw JSON matching this exact structure:

{
  "product_type": "food",
  "brand": "${brand ?? ''}",
  "nutrition_per_100": {
    "kcal": 250,
    "carbs_g": 30.0,
    "sugar_g": 12.0,
    "fat_g": 10.0,
    "sat_fat_g": 3.0,
    "salt_g": 0.5,
    "fiber_g": 2.0,
    "protein_g": 5.0
  },
  "nutrition_is_estimate": true,
  "serving_size_g": 50,
  "nova_group": 3,
  "additives": [
    {"code": "E330", "name": "Citric acid"}
  ],
  "cosmetic_ingredients": [
    {"name": "Glycerin", "concerns": ["helper"], "risk": "none"}
  ],
  "diet_flags": {
    "vegan": true,
    "gluten_free": true,
    "keto": false
  },
  "overview": "Comprehensive 100-160 word analysis in $targetLang reviewing the data and evaluating against the user's health goal.",
  "roast": "One witty line in $targetLang.",
  "key_takeaways": [
    "High sugar and saturated fat",
    "Contains 1 additive"
  ],
  "alternatives": [
    {"name": "Real Cleaner Alternative Name", "brand": "Brand", "reason": "80% less sugar"}
  ]
}''';
  }

  static Map<String, dynamic> _validateAndClean(Map<String, dynamic> raw) {
    final clean = Map<String, dynamic>.from(raw);

    // Clamp nutrition numbers
    final nut = clean['nutrition_per_100'];
    if (nut is Map) {
      double? clampVal(dynamic v, double min, double max) {
        if (v is num) return v.toDouble().clamp(min, max);
        return null;
      }

      final kcal = clampVal(nut['kcal'], 0.0, 950.0);
      final carbs = clampVal(nut['carbs_g'], 0.0, 100.0);
      final sugar = clampVal(nut['sugar_g'], 0.0, 100.0);
      final fat = clampVal(nut['fat_g'], 0.0, 100.0);
      final satFat = clampVal(nut['sat_fat_g'], 0.0, 100.0);
      final salt = clampVal(nut['salt_g'], 0.0, 30.0);
      final fiber = clampVal(nut['fiber_g'], 0.0, 50.0);
      final protein = clampVal(nut['protein_g'], 0.0, 100.0);
      clean['nutrition_per_100'] = {
        'kcal': kcal,
        'carbs_g': carbs,
        'sugar_g': sugar,
        'fat_g': fat,
        'sat_fat_g': satFat,
        'salt_g': salt,
        'fiber_g': fiber,
        'protein_g': protein,
      };
    }

    // Product type validation
    final pType = (clean['product_type'] as String?)?.toLowerCase().trim();
    if (pType != 'food' && pType != 'beverage' && pType != 'cosmetic' && pType != 'other') {
      clean['product_type'] = 'food';
    }

    // Preserve full in-depth editorial overview (up to 250 words)
    String overview = (clean['overview'] ?? clean['plain_english_breakdown'] ?? clean['health_summary'] ?? '')
        .toString()
        .trim();
    overview = _trimWords(overview, 250);
    clean['overview'] = overview;

    // Trim roast (max 20 words)
    String roast = (clean['roast'] ?? clean['brutal_roast'] ?? '').toString().trim();
    roast = _trimWords(roast, 20);
    clean['roast'] = roast;

    // Remove any alternative brand names from overview/roast
    final alts = clean['alternatives'];
    if (alts is List) {
      for (final alt in alts) {
        if (alt is Map && alt['brand'] != null) {
          final bName = alt['brand'].toString().toLowerCase().trim();
          if (bName.length > 2) {
            overview = overview.replaceAll(RegExp('\\b$bName\\b', caseSensitive: false), 'alternative');
            roast = roast.replaceAll(RegExp('\\b$bName\\b', caseSensitive: false), 'alternative');
          }
        }
      }
      clean['overview'] = overview;
      clean['roast'] = roast;
    }

    final rawTakeaways = clean['key_takeaways'];
    if (rawTakeaways is List) {
      clean['key_takeaways'] = rawTakeaways
          .map((e) => _trimWords(e.toString().trim(), 12))
          .where((e) => e.isNotEmpty)
          .take(3)
          .toList();
    } else {
      clean['key_takeaways'] = <String>[];
    }

    return clean;
  }

  static String _trimWords(String text, int maxWords) {
    if (text.isEmpty) return text;
    final words = text.split(RegExp(r'\s+'));
    if (words.length <= maxWords) return text;
    return '${words.take(maxWords).join(' ')}...';
  }

  /// Send a text prompt to DeepSeek via AiGateway and parse JSON response.
  static Future<Map<String, dynamic>?> _runInference(String prompt) async {
    try {
      requestCount++;
      
      final contentRaw = await AiGateway.complete(
        kind: 'analyze',
        messages: [
          {'role': 'system', 'content': 'You are a helpful assistant. You must ONLY output a valid JSON object matching the requested schema. Do not output conversational text or markdown blocks.'},
          {'role': 'user', 'content': prompt}
        ],
        timeout: const Duration(seconds: 22),
      );

      if (contentRaw.isEmpty) {
        debugPrint('AIService: DeepSeek returned empty content');
        return null;
      }

      String content = contentRaw;

      // Clean up model output — strip markdown fences if present
      content = content.trim();
      if (content.startsWith('```')) {
        content = content.replaceFirst(RegExp(r'^```(?:json)?\n?'), '');
        if (content.endsWith('```')) {
          content = content.substring(0, content.length - 3).trim();
        }
      }

      // Try to find JSON object in the response
      final jsonStart = content.indexOf('{');
      final jsonEnd = content.lastIndexOf('}');
      if (jsonStart != -1 && jsonEnd != -1 && jsonEnd > jsonStart) {
        content = content.substring(jsonStart, jsonEnd + 1);
      }

      final parsed = jsonDecode(content) as Map<String, dynamic>;
      debugPrint('AIService: Successfully parsed JSON with ${parsed.length} keys');
      return parsed;
    } on AiLimitReachedException {
      rethrow;
    } catch (e, stack) {
      debugPrint('AIService: *** DeepSeek inference FAILED *** $e');
      debugPrint('AIService: Stack: $stack');
      return null;
    }
  }

  /// Analyze a product by name using DeepSeek AI (v2 Contract).
  /// Returns null when offline or if the network request fails.
  static Future<Map<String, dynamic>?> analyzeProduct(
    String productName, {
    String healthGoal = 'General Wellness',
    String userPlan = 'free',
    bool isCosmetic = false,
    String skinType = 'Normal',
    String language = 'en',
    String? knownIngredients,
  }) async {
    final cleanName = productName.trim();

    // 1. Pre-check: Auto-detect cosmetic vs food by name
    bool resolvedCosmetic = isCosmetic;
    if (ProductLookupService.isLikelyCosmetic(cleanName)) {
      resolvedCosmetic = true;
    } else if (ProductLookupService.isLikelyFood(cleanName)) {
      resolvedCosmetic = false;
    }

    // 2. Check cache (v2 key: name_language_v2)
    final cacheKey = '${cleanName.toLowerCase()}_${language}_v2';
    if (_cache.containsKey(cacheKey)) return _cache[cacheKey]!;

    if (!_checkRateLimit(userPlan: userPlan)) {
      return _rateLimitAnalysis(cleanName, userPlan);
    }

    final aiMood = _getAIMood(isCosmetic: resolvedCosmetic);

    String searchContext = '';
    if (knownIngredients != null && knownIngredients.trim().isNotEmpty) {
      searchContext = '[Verified Barcode Database Ingredients]\nProduct: $cleanName\nIngredients: ${knownIngredients.trim()}\n';
    }

    // Try Open Facts if ingredients weren't already provided
    if (searchContext.isEmpty) {
      searchContext = await _searchOpenFacts(cleanName, resolvedCosmetic) ?? '';
    }

    // Try DeepSeek Search API (Official, real-time structured web data)
    if (searchContext.isEmpty) {
      searchContext = await _searchDeepSeekWeb(cleanName, resolvedCosmetic) ?? '';
    }

    // Free Web Scraper Fallback
    if (searchContext.isEmpty) {
      searchContext = await _searchDuckDuckGo(cleanName, resolvedCosmetic) ?? '';
    }

    final prompt = _buildProductPrompt(
      cleanName,
      verifiedIngredients: searchContext,
      healthGoal: healthGoal,
      aiMood: aiMood,
      language: language,
    );

    final rawResult = await _runInference(prompt);
    if (rawResult != null) {
      final cleaned = _validateAndClean(rawResult);

      // Trust AI classification if confident
      final aiProductType = (cleaned['product_type'] as String?)?.toLowerCase();
      if (aiProductType == 'cosmetic') {
        resolvedCosmetic = true;
      } else if (aiProductType == 'food' || aiProductType == 'beverage') {
        resolvedCosmetic = false;
      }

      // Build ProductFacts from cleaned JSON
      final nutMap = cleaned['nutrition_per_100'] as Map<String, dynamic>?;
      final nutrition = nutMap != null
          ? NutritionPer100(
              kcal: (nutMap['kcal'] as num?)?.toDouble(),
              carbsG: (nutMap['carbs_g'] as num?)?.toDouble(),
              sugarG: (nutMap['sugar_g'] as num?)?.toDouble(),
              fatG: (nutMap['fat_g'] as num?)?.toDouble(),
              satFatG: (nutMap['sat_fat_g'] as num?)?.toDouble(),
              saltG: (nutMap['salt_g'] as num?)?.toDouble(),
              fiberG: (nutMap['fiber_g'] as num?)?.toDouble(),
              proteinG: (nutMap['protein_g'] as num?)?.toDouble(),
            )
          : null;

      final rawAdds = cleaned['additives'] as List<dynamic>? ?? [];
      final additives = <AdditiveFact>[];
      for (final a in rawAdds) {
        if (a is Map) {
          final code = (a['code'] ?? '').toString();
          final name = (a['name'] ?? '').toString();
          final risk = AdditiveDatabase.evaluate('$code $name');
          additives.add(AdditiveFact(code: code, name: name, risk: risk));
        }
      }

      final rawCosm = cleaned['cosmetic_ingredients'] as List<dynamic>? ?? [];
      final cosmeticIngredients = <CosmeticIngredientFact>[];
      for (final c in rawCosm) {
        if (c is Map) {
          final name = (c['name'] ?? '').toString();
          cosmeticIngredients.add(CosmeticDatabase.evaluateIngredient(name));
        }
      }

      final pCategory = resolvedCosmetic
          ? ProductCategory.cosmetic
          : (aiProductType == 'beverage' ? ProductCategory.beverage : ProductCategory.food);

      final facts = ProductFacts(
        name: cleanName,
        brand: cleaned['brand']?.toString() ?? '',
        category: pCategory,
        nutrition: nutrition,
        servingSizeG: (cleaned['serving_size_g'] as num?)?.toDouble(),
        additives: additives,
        cosmeticIngredients: cosmeticIngredients,
        novaGroup: (cleaned['nova_group'] as num?)?.toInt(),
        sources: {
          'ai': FactSource.aiEstimate,
        },
      );

      // Deterministic Scoring
      final verdict = resolvedCosmetic
          ? ScoringService.scoreCosmetic(facts, skinType: skinType)
          : ScoringService.scoreFood(facts, goal: healthGoal);

      final finalVerdict = ProductVerdict(
        score: verdict.score,
        verdict: verdict.verdict,
        negatives: verdict.negatives,
        positives: verdict.positives,
        overview: cleaned['overview'] ?? '',
        roast: cleaned['roast'],
        alternatives: () {
          final List<Alternative> resolvedAlternatives = [];
          for (final alt in (cleaned['alternatives'] as List<dynamic>? ?? [])) {
            if (alt is Map && (alt['name']?.toString().trim().isNotEmpty ?? false)) {
              final aName = alt['name']!.toString().trim();
              final aBrand = alt['brand']?.toString().trim() ?? '';
              if (!aName.toLowerCase().contains('alternative name') && !aName.toLowerCase().contains('cleaner alternative')) {
                resolvedAlternatives.add(Alternative(
                  name: aName,
                  brand: aBrand,
                  score: (alt['score'] as num?)?.toInt() ?? 88,
                  verdict: Verdict.excellent,
                  reasonKey: alt['reason_key']?.toString(),
                  reason: alt['reason']?.toString(),
                ));
              }
            }
          }
          if (resolvedAlternatives.isEmpty && !resolvedCosmetic) {
            final verified = VerifiedSwapsDatabase.findSwapsFor(cleanName);
            resolvedAlternatives.addAll(verified.map((v) => v.toAlternative()));
          }
          return resolvedAlternatives;
        }(),
        hasEstimates: cleaned['nutrition_is_estimate'] == true,
        isCosmetic: resolvedCosmetic,
        breakdown: verdict.breakdown,
        keyTakeaways: (cleaned['key_takeaways'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
      );

      cleaned['product_facts'] = facts;
      cleaned['product_verdict'] = finalVerdict;
      cleaned['score100'] = finalVerdict.score;
      cleaned['verdict'] = finalVerdict.verdict.name;
      cleaned['schema'] = 2;
      cleaned['isCosmetic'] = resolvedCosmetic;
      cleaned['analysis_mode'] = resolvedCosmetic ? 'cosmetic' : 'food';
      cleaned['product_name'] = cleanName;
      cleaned['language'] = language;

      // Backward compatibility aliases
      cleaned['health_rating'] = (finalVerdict.score / 10.0).clamp(0.0, 10.0);
      cleaned['plain_english_breakdown'] = finalVerdict.overview;
      cleaned['brutal_roast'] = finalVerdict.roast ?? '';
      cleaned['health_summary'] = finalVerdict.overview;
      cleaned['nova_score'] = facts.novaGroup ?? 4;
      cleaned['red_flags'] = finalVerdict.negatives.map((n) => n.id).toList();
      cleaned['better_alternatives'] = finalVerdict.alternatives.map((a) => {'name': a.name, 'reason': a.brand}).toList();
      cleaned['smart_swap'] = finalVerdict.alternatives.isNotEmpty ? finalVerdict.alternatives.first.name : '';
      cleaned['calories_per_serving'] = nutrition?.kcal != null ? ((nutrition!.kcal! * ((facts.servingSizeG ?? 100) / 100.0)).round()) : 0;
      cleaned['radar_metrics'] = {
        'macros': (finalVerdict.score / 10.0).clamp(1.0, 10.0),
        'sugars': 5.0,
        'processing': facts.novaGroup == 4 ? 2.0 : 8.0,
        'longevity': (finalVerdict.score / 10.0).clamp(1.0, 10.0),
        'additives': additives.isEmpty ? 10.0 : 4.0,
      };

      _cache[cacheKey] = cleaned;
      return cleaned;
    }

    return null;
  }

  /// Analyze a label image via OCR text using DeepSeek AI (v2 Contract).
  static Future<Map<String, dynamic>?> analyzeLabelOCR(
    List<int> imageBytes, {
    String healthGoal = 'General Wellness',
    String userPlan = 'free',
    String? ocrText,
    bool isCosmetic = false,
    String skinType = 'Normal',
    String language = 'en',
  }) async {
    if (!_checkRateLimit(userPlan: userPlan)) {
      return _rateLimitAnalysis("Analyzed Label Data", userPlan);
    }

    final ingredientsText = ocrText ?? "Unknown ingredients";
    bool resolvedCosmetic = isCosmetic;
    if (ProductLookupService.isLikelyCosmetic(ingredientsText)) {
      resolvedCosmetic = true;
    } else if (ProductLookupService.isLikelyFood(ingredientsText)) {
      resolvedCosmetic = false;
    }

    final prompt = _buildProductPrompt(
      "Scanned Product Label",
      verifiedIngredients: ingredientsText,
      healthGoal: healthGoal,
      aiMood: _getAIMood(isCosmetic: resolvedCosmetic),
      language: language,
    );

    final rawResult = await _runInference(prompt);
    if (rawResult != null) {
      final cleaned = _validateAndClean(rawResult);

      final nutMap = cleaned['nutrition_per_100'] as Map<String, dynamic>?;
      final nutrition = nutMap != null
          ? NutritionPer100(
              kcal: (nutMap['kcal'] as num?)?.toDouble(),
              carbsG: (nutMap['carbs_g'] as num?)?.toDouble(),
              sugarG: (nutMap['sugar_g'] as num?)?.toDouble(),
              fatG: (nutMap['fat_g'] as num?)?.toDouble(),
              satFatG: (nutMap['sat_fat_g'] as num?)?.toDouble(),
              saltG: (nutMap['salt_g'] as num?)?.toDouble(),
              fiberG: (nutMap['fiber_g'] as num?)?.toDouble(),
              proteinG: (nutMap['protein_g'] as num?)?.toDouble(),
            )
          : null;

      final additives = <AdditiveFact>[];
      for (final a in (cleaned['additives'] as List<dynamic>? ?? [])) {
        if (a is Map) {
          final code = (a['code'] ?? '').toString();
          final name = (a['name'] ?? '').toString();
          additives.add(AdditiveFact(
            code: code,
            name: name,
            risk: AdditiveDatabase.evaluate('$code $name'),
          ));
        }
      }

      final cosmeticIngredients = <CosmeticIngredientFact>[];
      for (final c in (cleaned['cosmetic_ingredients'] as List<dynamic>? ?? [])) {
        if (c is Map) {
          final name = (c['name'] ?? '').toString();
          cosmeticIngredients.add(CosmeticDatabase.evaluateIngredient(name));
        }
      }

      final facts = ProductFacts(
        name: "Scanned Label",
        brand: cleaned['brand']?.toString() ?? '',
        category: resolvedCosmetic ? ProductCategory.cosmetic : ProductCategory.food,
        nutrition: nutrition,
        servingSizeG: (cleaned['serving_size_g'] as num?)?.toDouble(),
        additives: additives,
        cosmeticIngredients: cosmeticIngredients,
        novaGroup: (cleaned['nova_group'] as num?)?.toInt(),
        sources: {'ocr': FactSource.label},
      );

      final verdict = resolvedCosmetic
          ? ScoringService.scoreCosmetic(facts, skinType: skinType)
          : ScoringService.scoreFood(facts, goal: healthGoal);

      final finalVerdict = ProductVerdict(
        score: verdict.score,
        verdict: verdict.verdict,
        negatives: verdict.negatives,
        positives: verdict.positives,
        overview: cleaned['overview'] ?? '',
        roast: cleaned['roast'],
        hasEstimates: true,
        isCosmetic: resolvedCosmetic,
        breakdown: verdict.breakdown,
        keyTakeaways: (cleaned['key_takeaways'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
      );

      cleaned['product_facts'] = facts;
      cleaned['product_verdict'] = finalVerdict;
      cleaned['score100'] = finalVerdict.score;
      cleaned['verdict'] = finalVerdict.verdict.name;
      cleaned['schema'] = 2;
      cleaned['isCosmetic'] = resolvedCosmetic;
      cleaned['analysis_mode'] = resolvedCosmetic ? 'cosmetic' : 'food';
      cleaned['health_rating'] = (finalVerdict.score / 10.0).clamp(0.0, 10.0);
      cleaned['plain_english_breakdown'] = finalVerdict.overview;
      cleaned['brutal_roast'] = finalVerdict.roast ?? '';
      cleaned['health_summary'] = finalVerdict.overview;
      cleaned['nova_score'] = facts.novaGroup ?? 4;
      cleaned['red_flags'] = finalVerdict.negatives.map((n) => n.id).toList();

      return cleaned;
    }

    return null;
  }

  /// Chat with the AI Dietitian / Skincare Chemist about a specific product.
  static Future<String> chatWithDietitian(
    String productName,
    Map<String, dynamic>? aiResult,
    String userMessage, {
    String healthGoal = 'General Wellness',
    String userPlan = 'free',
    bool isCosmetic = false,
    String skinType = 'Normal',
    String language = 'en',
  }) async {
    if (!_checkRateLimit(userPlan: userPlan)) {
      return "You've reached your daily limit. Upgrade to Pro for unlimited access.";
    }

    final score = aiResult?['health_rating'] ?? 'unknown';
    final flags = aiResult?['red_flags'] ?? [];
    final aiMood = _getAIMood(isCosmetic: isCosmetic);

    final expertType = isCosmetic ? 'Clinical Skincare Chemist & Dermatologist' : 'Dietitian';
    final prompt = '''You are an elite, straightforward AI $expertType.
Product: $productName
${isCosmetic ? 'Skin Safety' : 'Health'} Score: $score
${isCosmetic ? 'Skin Type' : 'User Goal'}: ${isCosmetic ? '$skinType (Goal: $healthGoal)' : healthGoal}
${isCosmetic ? 'Detected Irritants / Flags' : 'Red Flags'}: $flags

ROAST INSTRUCTION / PERSONALITY: $aiMood

The user asks: "$userMessage"

Reply directly as an expert. Be concise (exactly 3 sentences). Plain text only, no markdown.
You MUST respond entirely in ${_languageName(language)}.''';

    try {
      final content = await AiGateway.complete(
        kind: 'chat',
        messages: [
          {'role': 'system', 'content': 'You are a helpful assistant.'},
          {'role': 'user', 'content': prompt}
        ],
        isPro: userPlan == 'pro' || userPlan == 'yearly',
        timeout: const Duration(seconds: 15),
      );

      if (content.isNotEmpty) {
        return content.trim();
      }
    } on AiLimitReachedException {
      return "You've reached your free daily message limit. Upgrade to Pro for unlimited AI Dietitian access.";
    } catch (e) {
      debugPrint('AIService chat error: $e');
      return "I'm having a little trouble connecting right now. Please try again in a moment.";
    }

    return "I'm having a little trouble connecting right now. Please try again in a moment.";
  }

  /// Chat with the AI Dietitian using the user's entire scan history.
  static Future<String> chatWithGeneralDietitian(
    String userMessage,
    List<Map<String, dynamic>> scanHistory,
    List<Map<String, dynamic>> chatHistory, {
    String healthGoal = 'General Wellness',
    String userPlan = 'free',
    String language = 'en',
  }) async {
    if (!_checkRateLimit(userPlan: userPlan)) {
      return "You've reached your daily limit. Upgrade to Pro for unlimited access.";
    }

    final recentScans = scanHistory.take(15).toList();
    final historyContext = recentScans.isEmpty
        ? "No scanned products yet."
        : recentScans.map((s) => "- ${s['name']} (Score: ${s['score']})").join("\n");

    final aiMood = _getAIMood(isCosmetic: false);

    final prompt = '''You are an elite, straightforward AI Dietitian. 
User Goal: $healthGoal

Here is a summary of the user's recently scanned products:
$historyContext

ROAST INSTRUCTION / PERSONALITY: $aiMood

You are currently having a conversation with the user. Answer their next message directly.
If they ask about a past product, reference it from their scan history. 
Be concise, helpful, and factually accurate. Plain text only, no markdown.

CRITICAL RULE: You CANNOT actually change, update, or edit the user's saved scans or database. If the user tells you the AI analysis was wrong (e.g. hallucinating added sugar in plain milk), acknowledge the error, explain the correct science, but DO NOT promise to "update the database" or "update the analysis" because you do not have the technical ability to do so.
You MUST respond entirely in ${_languageName(language)}.

User's new message: "$userMessage"''';

    final messages = <Map<String, String>>[
      {
        'role': 'system',
        'content':
            'You are a brilliant, empathetic, and brutally honest AI Dietitian. You MUST strictly adhere to the user\'s requested ROAST INSTRUCTION / PERSONALITY.'
      },
    ];

    // Cap chat history context to last 8 messages x 800 chars.
    final recentMessages = chatHistory.length > 8
        ? chatHistory.sublist(chatHistory.length - 8)
        : chatHistory;
    for (var msg in recentMessages) {
      final rawContent = (msg['content'] ?? '').toString();
      final clipped = rawContent.length > 800
          ? '${rawContent.substring(0, 800)}...'
          : rawContent;
      messages.add({
        'role': (msg['role'] ?? 'user').toString(),
        'content': clipped,
      });
    }

    // Add current prompt
    messages.add({'role': 'user', 'content': prompt});

    try {
      final content = await AiGateway.complete(
        kind: 'chat',
        messages: messages,
        isPro: userPlan == 'pro' || userPlan == 'yearly',
        timeout: const Duration(seconds: 15),
      );

      if (content.isNotEmpty) {
        return content.trim();
      }
    } on AiLimitReachedException {
      rethrow;
    } catch (e) {
      debugPrint('AIService general chat error: $e');
      return "I'm having a little trouble connecting right now. Please try again in a moment.";
    }

    return "I'm having a little trouble connecting right now. Please try again in a moment.";
  }

  /// Identify a product from an image (text-only fallback)
  static Future<String> identifyImage(
    List<int> imageBytes, {
    String userPlan = 'free',
  }) async {
    return "Unknown Product";
  }

  /// Discovers real, commercially available clean swaps for any product query
  /// using live DeepSeek Web Search grounded with nutritional science analysis.
  static Future<List<VerifiedSwapItem>> findWebSwaps(
    String query, {
    String language = 'en',
    bool isPro = false,
  }) async {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return const [];

    // 1. Search the web for clean alternatives using DeepSeek Search
    final searchQuery = 'clean healthy alternative to $cleanQuery organic seed oil free brands';
    List<Map<String, dynamic>> searchResults = [];
    try {
      searchResults = await AiGateway.search(
        query: searchQuery,
        count: 5,
      );
    } catch (e) {
      debugPrint('AIService.findWebSwaps: web search failed ($e), falling back to synthesis/catalog');
    }

    // 2. Synthesize with DeepSeek completions to get clean, structured swaps
    final targetLang = _languageName(language);
    final webContext = searchResults.map((r) =>
      "- ${r['title']}: ${r['summary'] ?? r['snippet'] ?? ''}"
    ).join('\n');

    final prompt = '''
You are a master nutritional biochemist and clean-label food detective.
The user wants clean, healthy, commercially available grocery alternatives to: "$cleanQuery".

\${webContext.isNotEmpty ? 'Live Web Search Results:\n$webContext\n' : ''}

Task:
Identify 2 to 4 REAL, highly-rated, commercially available clean-label products that serve as direct healthier swaps for "$cleanQuery".
Rules:
1. ONLY recommend real products from real clean brands (e.g. Siete, Spindrift, Hu, Chosen Foods, Simple Mills, Poppi, Olipop, Primal Kitchen, LesserEvil, Jackson's, Purely Elizabeth, etc.) or well-known clean products found in stores.
2. Health score must be an integer between 78 and 100.
3. "reason" MUST clearly explain WHY this swap is better (e.g., "Uses 100% avocado oil instead of inflammatory seed oils, zero artificial dyes, and 85% less sugar.").
4. "cleanHighlights" MUST be a list of 2-3 short positive chips (e.g. ["Zero Seed Oils", "Organic", "No Added Sugar"]).
5. ALL text values ("reason", "cleanHighlights") MUST be written in $targetLang.
6. Output MUST be valid JSON only, formatted exactly as:
{
  "swaps": [
    {
      "name": "Product Name",
      "brand": "Brand Name",
      "score": 92,
      "reason": "Why it is better in $targetLang",
      "cleanHighlights": ["Highlight 1", "Highlight 2"]
    }
  ]
}
''';

    try {
      var content = await AiGateway.complete(
        kind: 'alt_lookup',
        messages: [
          {'role': 'system', 'content': 'You are a clean-label food expert. Output ONLY valid JSON.'},
          {'role': 'user', 'content': prompt},
        ],
        isPro: isPro,
        timeout: const Duration(seconds: 14),
      );

      if (content.startsWith('```')) {
        content = content.replaceFirst(RegExp(r'^```(?:json)?\n?'), '');
        if (content.endsWith('```')) {
          content = content.substring(0, content.length - 3).trim();
        }
      }
      final jsonStart = content.indexOf('{');
      final jsonEnd = content.lastIndexOf('}');
      if (jsonStart != -1 && jsonEnd != -1 && jsonEnd > jsonStart) {
        content = content.substring(jsonStart, jsonEnd + 1);
      }

      final decoded = jsonDecode(content);
      if (decoded is Map && decoded['swaps'] is List) {
        final List<VerifiedSwapItem> results = [];
        for (final item in (decoded['swaps'] as List)) {
          if (item is Map) {
            final name = item['name']?.toString().trim() ?? '';
            final brand = item['brand']?.toString().trim() ?? '';
            final score = (item['score'] as num?)?.toInt().clamp(70, 100) ?? 85;
            final reason = item['reason']?.toString().trim() ?? '';
            final highlights = (item['cleanHighlights'] as List<dynamic>? ?? [])
                .map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .toList();

            if (name.isNotEmpty) {
              results.add(VerifiedSwapItem(
                name: name,
                brand: brand,
                score: score,
                categoryKey: 'web_search',
                reason: reason.isNotEmpty ? reason : 'Clean alternative to $cleanQuery.',
                cleanHighlights: highlights.isNotEmpty ? highlights : ['Clean Ingredients', 'Low Processing'],
              ));
            }
          }
        }
        if (results.isNotEmpty) return results;
      }
    } on AiLimitReachedException {
      rethrow;
    } catch (e) {
      debugPrint('AIService.findWebSwaps error: $e');
    }

    // 3. Fallback to offline catalog if web synthesis failed
    return VerifiedSwapsDatabase.findSwapsFor(cleanQuery);
  }

  static Map<String, dynamic> _rateLimitAnalysis(
      String name, String userPlan) {
    final upgradeMsg = userPlan == 'free'
        ? "Upgrade to Pro for unlimited scans."
        : "You have reached your daily limit. Please try again tomorrow.";
    return {
      "nova_score": 0,
      "health_rating": 0.0,
      "ancestral_score": 0.0,
      "toxicity_score": 10.0,
      "brutal_roast":
          "You used up all your daily scans. ${userPlan == 'free' ? 'Time to upgrade.' : 'Impressive dedication.'}",
      "plain_english_breakdown": "You've exhausted your AI analysis quota for the day. Please upgrade or return tomorrow.",
      "smart_swap": upgradeMsg,
      "calories_per_serving": 0,
      "manufacturing_process": "Daily scan limit reached.",
      "image_search_query": "error",
      "health_summary": "Daily Limit Exceeded. $upgradeMsg",
      "red_flags": ["DAILY LIMIT REACHED"],
      "better_alternatives": [],
      "radar_metrics": {
        "macros": 0.0,
        "sugars": 0.0,
        "processing": 0.0,
        "longevity": 0.0,
        "additives": 0.0
      }
    };
  }
}
