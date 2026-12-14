import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/cached_product.dart';
import '../models/product_facts.dart';
import '../models/product_verdict.dart';
import '../data/additive_risk.dart';
import '../data/cosmetic_risk.dart';
import 'offline_db_service.dart';
import 'scoring_service.dart';
import 'ai_gateway.dart';

class ProductLookupService {
  static const Duration _connectTimeout = Duration(milliseconds: 3500);
  static const Duration _totalTimeout = Duration(seconds: 6);

  static Future<http.Response> _timedHttpGet(
    Uri uri, {
    Map<String, String>? headers,
  }) async {
    for (var attempt = 0; attempt < 2; attempt++) {
      final rawClient = HttpClient()..connectionTimeout = _connectTimeout;
      final ioClient = IOClient(rawClient);
      try {
        final response = await ioClient
            .get(uri, headers: headers)
            .timeout(_totalTimeout);
        if (response.statusCode >= 500 && attempt == 0) {
          await Future.delayed(const Duration(milliseconds: 250));
          continue;
        }
        return response;
      } on TimeoutException {
        if (attempt == 0) {
          await Future.delayed(const Duration(milliseconds: 250));
          continue;
        }
        rethrow;
      } on SocketException {
        if (attempt == 0) {
          await Future.delayed(const Duration(milliseconds: 250));
          continue;
        }
        rethrow;
      } finally {
        ioClient.close();
      }
    }
    throw TimeoutException('HTTP lookup failed after retry', _totalTimeout);
  }
  static Future<bool> _hasInternetConnection() async {
    try {
      final result = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 3));
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static const List<String> _garbageNamePatterns = [
    'find isbn',
    'isbn',
    'barcode lookup',
    'barcodelookup',
    'product lookup',
    'search upc',
    'search ean',
    'ean search',
    'upc lookup',
    'ean lookup',
    'gtin lookup',
    'search results',
    'code not found',
    'not found',
    'unknown product',
    'no results',
    'barcode database',
    'barcode directory',
    'upc database',
    'ean database',
    'go-upc',
    'upcitemdb',
    'buy online',
    'price history',
    'scan barcode',
    'product search',
    'lookup barcode',
    'check barcode',
    'barcode index',
    'barcode spider',
    'barcode report',
    'invalid barcode',
    'error 404',
    'page not found',
    'access denied',
    'just a moment',
    'cloudflare',
  ];

  /// Clean HTML entities, tags, and trailing directory suffixes from a scraped product name.
  static String cleanProductName(String rawName, {String barcode = ''}) {
    String cleaned = rawName
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&#x27;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&ndash;', '-')
        .replaceAll('&mdash;', '-')
        .replaceAll('&nbsp;', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (barcode.isNotEmpty) {
      cleaned = cleaned.replaceAll(barcode, '').trim();
    }

    // Strip common barcode directory prefixes/suffixes
    cleaned = cleaned
        .replaceAll(
          RegExp(
            r'\s*[\|\-–—:]\s*(Barcode Lookup|Go-UPC|UPCitemdb|Open Food Facts|Open Beauty Facts|Brocade|EAN-Search|Barcode Spider|UPC Index).*$',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(
          RegExp(r'^(UPC|EAN|GTIN|Barcode)\s*[:#\-]?\s*', caseSensitive: false),
          '',
        )
        .replaceAll(RegExp(r'^[\|\-–—:;,\s]+|[\|\-–—:;,\s]+$'), '')
        .trim();

    return cleaned;
  }

  /// Strictly validates whether a resolved string is a genuine product name
  /// and not a scraped site header (like "Find ISBN" or "Unknown").
  static bool isValidProductName(String? rawName, [String barcode = '']) {
    if (rawName == null) return false;
    final cleaned = cleanProductName(rawName, barcode: barcode);
    if (cleaned.length < 3 || cleaned.length > 180) return false;

    final lower = cleaned.toLowerCase();
    if (lower == 'unknown' ||
        lower == 'null' ||
        lower == 'n/a' ||
        lower == 'none' ||
        lower == 'product' ||
        lower == 'item' ||
        lower == 'cosmetic' ||
        lower == 'makeup' ||
        lower == 'skincare') {
      return false;
    }

    // Reject purely numeric strings or strings that match the barcode
    if (RegExp(r'^\d+$').hasMatch(cleaned.replaceAll(' ', ''))) {
      return false;
    }
    if (barcode.isNotEmpty && cleaned == barcode.trim()) {
      return false;
    }

    for (final pattern in _garbageNamePatterns) {
      if (lower.contains(pattern)) {
        return false;
      }
    }

    // Require at least 2 alphabetic characters
    final alphaCount = RegExp(r'[a-zA-Z\u00C0-\u024F\u0600-\u06FF]')
        .allMatches(cleaned)
        .length;
    if (alphaCount < 2) return false;

    return true;
  }

  // ── Smart Product Type Classification (Cosmetic vs Food) ──
  static final Set<String> _cosmeticKeywords = {
    // Skincare / Moisturizers / Creams
    'cream', 'creme', 'crème', 'crema', 'lotion', 'loción', 'moisturizer', 'moisturiser', 'moisturizing',
    'hydrating', 'hydration', 'hydratant', 'balm', 'salve', 'ointment', 'emulsion',
    // Cleansers / Washes / Peels
    'cleanser', 'cleansing', 'face wash', 'facewash', 'body wash', 'bodywash', 'shower gel', 'micellar', 'micellaire',
    'makeup remover', 'scrub', 'exfoliant', 'exfoliating', 'peel', 'peeling',
    // Serums / Actives / Treatments
    'serum', 'sérum', 'essence', 'ampoule', 'toner', 'tonique', 'retinol', 'retinoid', 'tretinoin', 'niacinamide',
    'hyaluronic', 'salicylic', 'glycolic', 'aha', 'bha', 'pha', 'ceramide', 'ceramides', 'collagen', 'peptide',
    'peptides', 'squalane', 'azelaic', 'benzoyl peroxide', 'anti-aging', 'anti-wrinkle', 'anti aging', 'anti wrinkle',
    'dark circle', 'under eye', 'pimple', 'blemish', 'acne',
    // Sun protection
    'sunscreen', 'sun screen', 'sunblock', 'sun block', 'spf', 'uv', 'broad spectrum', 'solar', 'protector solar',
    // Haircare
    'shampoo', 'champú', 'shampoing', 'conditioner', 'acondicionador', 'hair oil', 'hair mask', 'hair serum',
    'hair spray', 'hairspray', 'dry shampoo', 'leave-in', 'leave in', 'pomade', 'hair wax', 'scalp', 'dandruff',
    // Body & Personal Care
    'deodorant', 'antiperspirant', 'desodorante', 'body butter', 'body mist', 'hand cream', 'foot cream',
    'shaving cream', 'shave gel', 'aftershave', 'beard oil', 'beard balm', 'perfume', 'parfum', 'eau de parfum',
    'eau de toilette', 'cologne', 'fragrance', 'toothpaste', 'mouthwash',
    // Makeup & Beauty
    'foundation', 'concealer', 'bb cream', 'cc cream', 'primer', 'setting spray', 'powder', 'blush', 'bronzer',
    'highlighter', 'mascara', 'eyeliner', 'eyeshadow', 'eyebrow', 'lipstick', 'lip gloss', 'lip balm', 'lip liner',
    'lip tint', 'lip oil', 'chapstick', 'nail polish', 'cuticle oil', 'makeup', 'make-up', 'cosmetic', 'cosmetics',
    // Multilingual Arabic cosmetic terms
    'كريم', 'مرطب', 'سيروم', 'غسول', 'شامبو', 'بلسم', 'واقي شمس', 'عطر', 'مزيل عرق', 'مكياج', 'تونر', 'مقشر',
  };

  static final Set<String> _cosmeticBrands = {
    'cerave', 'la roche-posay', 'la roche posay', 'laroche', 'cetaphil', 'the ordinary', 'neutrogena', 'nivea',
    'eucerin', 'bioderma', 'aveeno', 'olay', 'dove', 'garnier', 'paula\'s choice', 'clinique', 'estee lauder',
    'estée lauder', 'kiehl\'s', 'kiehls', 'cosrx', 'laneige', 'beauty of joseon', 'shiseido', 'vichy', 'avène',
    'avene', 'vaseline', 'aquaphor', 'burt\'s bees', 'maybelline', 'l\'oreal', 'loreal', 'nyx', 'mac cosmetics',
    'fenty', 'rare beauty', 'charlotte tilbury', 'urban decay', 'elf cosmetics', 'huda beauty', 'head & shoulders',
    'pantene', 'tresemme', 'ogx', 'moroccanoil', 'kerastase', 'redken', 'olaplex', 'glow recipe', 'dior beauty',
    'chanel beauty', 'sol de janeiro', 'drunk elephant', 'sunday riley', 'origins', 'the inkey list', 'inkey list',
    'innisfree', 'anua', 'skin1004', 'some by mi', 'rohto', 'hada labo', 'biore', 'bioré', 'supergoop', 'isntree',
    'round lab', 'haruharu', 'medicube', 'tatcha', 'fresh', 'caudalie', 'l\'occitane', 'loccitane', 'sephora',
    'bath & body works', 'victoria\'s secret', 'glossier', 'morphe', 'tarte', 'benefit cosmetics', 'anastasia beverly hills',
  };

  static final Set<String> _foodKeywords = {
    'chips', 'crisps', 'snack', 'snacks', 'popcorn', 'pretzel', 'pretzels', 'crackers', 'cookie', 'cookies',
    'biscuit', 'biscuits', 'chocolate', 'candy', 'candies', 'gummy', 'gummies', 'sweets', 'cereal', 'granola',
    'oats', 'oatmeal', 'juice', 'soda', 'cola', 'drink', 'beverage', 'energy drink', 'water', 'tea', 'coffee',
    'latte', 'espresso', 'beer', 'wine', 'milk', 'cheese', 'yogurt', 'yoghurt', 'butter', 'bread', 'toast',
    'bagel', 'tortilla', 'wrap', 'croissant', 'cake', 'muffin', 'pasta', 'spaghetti', 'noodle', 'noodles',
    'ramen', 'rice', 'sauce', 'ketchup', 'mayonnaise', 'mayo', 'mustard', 'vinegar', 'soup', 'meat', 'beef',
    'chicken', 'turkey', 'pork', 'bacon', 'sausage', 'tuna', 'salmon', 'pizza', 'burger', 'ice cream',
    // Multilingual Arabic food terms
    'شيبس', 'بسكويت', 'شوكولاتة', 'عصير', 'حليب', 'جبن', 'زبادي', 'خبز', 'مكرونة', 'صلصة', 'قهوة', 'شاي', 'لحم', 'دجاج',
  };

  /// Determines whether a product name is likely a topical cosmetic, skincare,
  /// haircare, makeup, or personal care product rather than food.
  static bool isLikelyCosmetic(String? rawName) {
    if (rawName == null) return false;
    final lower = rawName.toLowerCase().trim();
    if (lower.isEmpty) return false;

    // Check cosmetic brands first (exact substring match)
    for (final brand in _cosmeticBrands) {
      if (lower.contains(brand)) {
        return true;
      }
    }

    // Check cosmetic keywords as words or distinct fragments
    final tokens = lower.replaceAll(RegExp(r'[^a-z0-9\u0600-\u06FF\s]'), ' ').split(RegExp(r'\s+'));
    for (final token in tokens) {
      if (_cosmeticKeywords.contains(token)) {
        return true;
      }
    }

    // Check multi-word cosmetic phrases (e.g. "face wash", "body wash", "lip balm", "sun screen")
    for (final keyword in _cosmeticKeywords) {
      if (keyword.contains(' ') && lower.contains(keyword)) {
        return true;
      }
    }

    return false;
  }

  /// Determines whether a product name is likely an edible food/beverage.
  /// (If it matches cosmetic terms like "body lotion" or "cleanser", it returns false).
  static bool isLikelyFood(String? rawName) {
    if (rawName == null) return false;
    if (isLikelyCosmetic(rawName)) return false; // Cosmetic overrides food (e.g. "oat milk cleanser")

    final lower = rawName.toLowerCase().trim();
    if (lower.isEmpty) return false;

    final tokens = lower.replaceAll(RegExp(r'[^a-z0-9\u0600-\u06FF\s]'), ' ').split(RegExp(r'\s+'));
    for (final token in tokens) {
      if (_foodKeywords.contains(token)) {
        return true;
      }
    }

    for (final keyword in _foodKeywords) {
      if (keyword.contains(' ') && lower.contains(keyword)) {
        return true;
      }
    }

    return false;
  }

  static Map<String, dynamic> _withCosmeticTag(Map<String, dynamic> result, {bool defaultCosmetic = false}) {
    if (result['found'] == true) {
      final name = result['name']?.toString() ?? '';
      final isCosm = result['isCosmetic'] == true ||
          defaultCosmetic ||
          isLikelyCosmetic(name);
      result['isCosmetic'] = isCosm;
    }
    return result;
  }

  static final Map<String, Future<Map<String, dynamic>>> _inFlightLookups = {};
  static final Map<String, DateTime> _negativeCache = {};
  static const Duration _negativeCacheTtl = Duration(minutes: 5);
  static const int _negativeCacheMaxEntries = 100;

  @visibleForTesting
  static void clearLookupCachesForTest() {
    _inFlightLookups.clear();
    _negativeCache.clear();
  }

  /// Main lookup cascade (deduplicates concurrent calls & caches recent misses).
  static Future<Map<String, dynamic>> lookupBarcode(
    String barcode, {
    bool isCosmetic = false,
  }) {
    final normalizedBarcode = barcode.trim();
    if (normalizedBarcode.isEmpty) {
      return Future.value({'found': false, 'barcode': normalizedBarcode});
    }

    final cachedMissAt = _negativeCache[normalizedBarcode];
    if (cachedMissAt != null) {
      if (DateTime.now().difference(cachedMissAt) < _negativeCacheTtl) {
        return Future.value({'found': false, 'barcode': normalizedBarcode});
      }
      _negativeCache.remove(normalizedBarcode);
    }

    final existing = _inFlightLookups[normalizedBarcode];
    if (existing != null) {
      return existing;
    }

    final future = () async {
      try {
        final result = await _lookupBarcodeImpl(
          normalizedBarcode,
          isCosmetic: isCosmetic,
        );
        if (result['found'] != true && result['networkError'] != true) {
          if (_negativeCache.length >= _negativeCacheMaxEntries) {
            _negativeCache.remove(_negativeCache.keys.first);
          }
          _negativeCache[normalizedBarcode] = DateTime.now();
        }
        return result;
      } finally {
        _inFlightLookups.remove(normalizedBarcode);
      }
    }();

    _inFlightLookups[normalizedBarcode] = future;
    return future;
  }

  static Future<Map<String, dynamic>> _lookupBarcodeImpl(String barcode, {bool isCosmetic = false}) async {
    debugPrint('------ BARCODE LOOKUP START: $barcode (isCosmetic: $isCosmetic) ------');
    String normalizedBarcode = barcode.trim();

    // ── 1. Offline SQLite DB (instant) ──
    if (OfflineDBService.isCatalogReady) {
      final offlineResult = await OfflineDBService.lookupBarcode(normalizedBarcode);
      if (offlineResult != null &&
          isValidProductName(offlineResult['name']?.toString(), normalizedBarcode)) {
        debugPrint('OFFLINE DB HIT: ${offlineResult['name']}');
        return _withCosmeticTag(offlineResult, defaultCosmetic: isCosmetic);
      }
      if (normalizedBarcode.length == 12) {
        final eanResult = await OfflineDBService.lookupBarcode('0$normalizedBarcode');
        if (eanResult != null &&
            isValidProductName(eanResult['name']?.toString(), normalizedBarcode)) {
          debugPrint('OFFLINE DB HIT (EAN): ${eanResult['name']}');
          return _withCosmeticTag(eanResult, defaultCosmetic: isCosmetic);
        }
      }
    }
    if (OfflineDBService.isReady) {
      final userProd = await OfflineDBService.getUserProduct(normalizedBarcode);
      if (userProd != null) {
        final userProdName = userProd['product_name']?.toString() ?? '';
        if (isValidProductName(userProdName, normalizedBarcode)) {
          debugPrint('OFFLINE USER PRODUCT HIT: $userProdName');
          return _withCosmeticTag({
            'found': true,
            'name': cleanProductName(userProdName, barcode: normalizedBarcode),
            'barcode': normalizedBarcode,
            'ingredients': userProd['ingredients_text']?.toString() ?? '',
            'source': 'UserProductDB',
          }, defaultCosmetic: isCosmetic);
        } else {
          await OfflineDBService.deleteUserProduct(normalizedBarcode);
        }
      }
    }

    // ── 2. Local Hive cache (user corrections) ──
    try {
      final box = Hive.box('barcode_db');
      if (box.containsKey(normalizedBarcode)) {
        final cached = box.get(normalizedBarcode) as CachedProduct;
        if (!cached.isExpired &&
            isValidProductName(cached.name, normalizedBarcode)) {
          debugPrint('LOCAL HIVE CACHE HIT: ${cached.name}');
          return _withCosmeticTag({
            'found': true,
            'name': cleanProductName(cached.name, barcode: normalizedBarcode),
            'barcode': cached.barcode,
            'source': 'LocalCache',
          }, defaultCosmetic: isCosmetic);
        } else {
          debugPrint('Purging invalid/expired Hive cache for $normalizedBarcode: ${cached.name}');
          await box.delete(normalizedBarcode);
        }
      }
    } catch (e) {
      debugPrint('Hive DB read error: $e');
    }

    // Check internet connectivity before running sequential online APIs
    if (!await _hasInternetConnection()) {
      debugPrint('OFFLINE DETECTED: Cannot reach online barcode databases for $barcode');
      return {'found': false, 'barcode': barcode, 'networkError': true};
    }

    int networkSuccessCount = 0;
    int networkErrorCount = 0;

    // ── 3. Supabase global cache (INSTANT AI CACHING) ──
    try {
      final supabaseResult = await _trySupabase(normalizedBarcode);
      if (supabaseResult != null && supabaseResult['found'] == true) {
        debugPrint('SUPABASE CACHE HIT: ${supabaseResult['name']}');
        return _withCosmeticTag(supabaseResult, defaultCosmetic: isCosmetic);
      }
    } catch (e) {
      debugPrint('Supabase lookup error: $e');
    }

    // ── 4. Omni-Database Waterfall ──
    
    // A. Open Beauty / Products / Food Facts API
    try {
      final apiResult = await _tryOpenFactsAndScore(normalizedBarcode, isCosmetic);
      networkSuccessCount++;
      if (apiResult != null && apiResult['found'] == true) {
        debugPrint('OPEN FACTS API HIT: ${apiResult['name']}');
        _cacheToSupabase(normalizedBarcode, apiResult);
        return _withCosmeticTag(apiResult, defaultCosmetic: isCosmetic);
      }
      if (normalizedBarcode.length == 12) {
        final eanResult = await _tryOpenFactsAndScore('0$normalizedBarcode', isCosmetic);
        if (eanResult != null && eanResult['found'] == true) {
          debugPrint('OPEN FACTS API HIT (EAN): ${eanResult['name']}');
          _cacheToSupabase(normalizedBarcode, eanResult);
          return _withCosmeticTag(eanResult, defaultCosmetic: isCosmetic);
        }
      } else if (normalizedBarcode.length == 13 && normalizedBarcode.startsWith('0')) {
        final upc12 = normalizedBarcode.substring(1);
        final upcResult = await _tryOpenFactsAndScore(upc12, isCosmetic);
        if (upcResult != null && upcResult['found'] == true) {
          debugPrint('OPEN FACTS API HIT (UPC-12): ${upcResult['name']}');
          _cacheToSupabase(normalizedBarcode, upcResult);
          return _withCosmeticTag(upcResult, defaultCosmetic: isCosmetic);
        }
      }
    } catch (e) {
      networkErrorCount++;
      debugPrint('OPEN FACTS API error: $e');
    }

    // B/C/D. Secondary barcode APIs fetched concurrently to minimize latency
    final secondaryResults = await Future.wait<Map<String, dynamic>?>([
      () async {
        try {
          final r = await _tryGoUpcScraper(normalizedBarcode, isCosmetic: isCosmetic);
          networkSuccessCount++;
          return r;
        } catch (e) {
          networkErrorCount++;
          debugPrint('GO-UPC SCRAPER error: $e');
          return null;
        }
      }(),
      () async {
        try {
          final r = await _tryBrocade(normalizedBarcode);
          networkSuccessCount++;
          return r;
        } catch (e) {
          networkErrorCount++;
          debugPrint('BROCADE API error: $e');
          return null;
        }
      }(),
      () async {
        try {
          var r = await _tryUpcItemDb(normalizedBarcode);
          networkSuccessCount++;
          if ((r == null || r['found'] != true) &&
              normalizedBarcode.length == 13 &&
              normalizedBarcode.startsWith('0')) {
            r = await _tryUpcItemDb(normalizedBarcode.substring(1));
          }
          return r;
        } catch (e) {
          networkErrorCount++;
          debugPrint('UPCITEMDB API error: $e');
          return null;
        }
      }(),
    ]);
    for (final hit in secondaryResults) {
      if (hit != null && hit['found'] == true) {
        debugPrint('SECONDARY BARCODE HIT: ${hit['name']}');
        _cacheToSupabase(normalizedBarcode, hit);
        return _withCosmeticTag(hit, defaultCosmetic: isCosmetic);
      }
    }

    // ── 5. DeepSeek Web Search API (Real-Time Structured Web Intelligence) ──
    try {
      final deepSeekResult = await _tryDeepSeekSearch(normalizedBarcode, isCosmetic);
      networkSuccessCount++;
      if (deepSeekResult != null && deepSeekResult['found'] == true) {
        debugPrint('DEEPSEEK SEARCH HIT: ${deepSeekResult['name']}');
        _cacheToSupabase(normalizedBarcode, deepSeekResult);
        return _withCosmeticTag(deepSeekResult, defaultCosmetic: isCosmetic);
      }
    } catch (e) {
      networkErrorCount++;
      debugPrint('DEEPSEEK SEARCH error: $e');
    }

    // ── 6. DuckDuckGo Scraper Fallback (Strictly Validated) ──
    try {
      final scraperResult = await _tryDuckDuckGoScraper(normalizedBarcode, isCosmetic);
      networkSuccessCount++;
      if (scraperResult != null && scraperResult['found'] == true) {
        debugPrint('DUCKDUCKGO SCRAPER HIT: ${scraperResult['name']}');
        return _withCosmeticTag(scraperResult, defaultCosmetic: isCosmetic);
      }
    } catch (e) {
      networkErrorCount++;
      debugPrint('SCRAPER error: $e');
    }

    // ── 7. Not found anywhere ──
    debugPrint('LOOKUP FAILED for $barcode');
    final isNetworkFailure = networkSuccessCount == 0 && networkErrorCount > 0;
    return {
      'found': false,
      'barcode': barcode,
      if (isNetworkFailure) 'networkError': true,
    };
  }

  /// Query Supabase products table (validates product name so poisoned rows are skipped)
  static Future<Map<String, dynamic>?> _trySupabase(String barcode) async {
    try {
      final response = await Supabase.instance.client
          .from('products')
          .select()
          .eq('barcode', barcode)
          .maybeSingle();

      if (response != null) {
        String rawName = (response['name'] ?? '').toString().trim();
        final aiAnalysis = response['ai_analysis'];
        if (!isValidProductName(rawName, barcode) && aiAnalysis is Map) {
          final aiName = aiAnalysis['product_name']?.toString().trim() ?? '';
          if (isValidProductName(aiName, barcode)) {
            rawName = aiName;
          }
        }
        if (!isValidProductName(rawName, barcode)) {
          debugPrint('Supabase row for $barcode has invalid name "$rawName" — skipping to re-fetch');
          return null;
        }
        final cleanName = cleanProductName(rawName, barcode: barcode);
        final computed = ScoringService.computeScore(
          productName: cleanName,
          brand: response['brand'],
          ingredients: response['ingredients'],
          sugarG: (response['sugar_g'] as num?)?.toDouble(),
          satFatG: (response['sat_fat_g'] as num?)?.toDouble(),
          sodiumMg: (response['sodium_mg'] as num?)?.toDouble(),
          calories: (response['calories'] as num?)?.toInt(),
        );
        final imageUrl = response['image_url']?.toString().trim();
        return {
          'found': true,
          'name': cleanName,
          'brand': response['brand'] ?? '',
          'barcode': barcode,
          'imageUrl': (imageUrl != null && imageUrl.isNotEmpty) ? imageUrl : null,
          'ingredients': response['ingredients'] ?? '',
          'source': 'Supabase',
          'ai_analysis': aiAnalysis,
          'sugar_g': response['sugar_g'],
          'sat_fat_g': response['sat_fat_g'],
          'sodium_mg': response['sodium_mg'],
          'calories': response['calories'],
          'product_facts': computed['product_facts'],
          'product_verdict': computed['product_verdict'],
          'result': computed,
        };
      }
    } catch (e) {
      debugPrint('Supabase error: $e');
    }
    return null;
  }

  /// Query Open Beauty / Products / Food Facts API cascade.
  /// In Cosmetic mode, queries OpenBeautyFacts -> OpenProductsFacts -> OpenFoodFacts.
  static Future<Map<String, dynamic>?> _tryOpenFactsAndScore(String barcode, bool isCosmetic) async {
    final endpoints = isCosmetic
        ? const [
            'https://world.openbeautyfacts.org/api/v2/product',
            'https://world.openproductsfacts.org/api/v2/product',
            'https://world.openfoodfacts.org/api/v2/product',
          ]
        : const [
            'https://world.openfoodfacts.org/api/v2/product',
            'https://world.openbeautyfacts.org/api/v2/product',
          ];

    for (final baseUrl in endpoints) {
      try {
        final response = await _timedHttpGet(
          Uri.parse('$baseUrl/$barcode.json'),
          headers: {
            'User-Agent': 'yuckApp/7.0 (Android) zyad1-dev',
            'Accept': 'application/json',
          },
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if ((data['status'] == 'success' || data['status'] == 1) &&
              data['product'] != null) {
            final product = data['product'];
            final rawName = (product['product_name'] ??
                    product['product_name_en'] ??
                    product['generic_name'] ??
                    '')
                .toString()
                .trim();
            final brand = (product['brands'] ?? '').toString().trim();
            final ingredients = (product['ingredients_text'] ??
                    product['ingredients_text_en'] ??
                    product['ingredients_text_with_allergens'] ??
                    '')
                .toString()
                .trim();
            final imageUrl = (product['image_front_url'] ??
                    product['image_url'] ??
                    '')
                .toString()
                .trim();

            if (isValidProductName(rawName, barcode)) {
              final cleanedName = cleanProductName(rawName, barcode: barcode);
              String fullDisplay = brand.isNotEmpty &&
                      !cleanedName.toLowerCase().contains(brand.toLowerCase())
                  ? '$brand $cleanedName'
                  : cleanedName;

              // Extract full nutriments
              final nutriments = product['nutriments'] as Map<String, dynamic>?;
              double? kcal = (nutriments?['energy-kcal_100g'] as num?)?.toDouble() ??
                  ((nutriments?['energy_100g'] as num?)?.toDouble() != null
                      ? ((nutriments!['energy_100g'] as num).toDouble() / 4.184)
                      : null);
              double? carbsG = (nutriments?['carbohydrates_100g'] as num?)?.toDouble();
              double? sugarG = (nutriments?['sugars_100g'] as num?)?.toDouble();
              double? fatG = (nutriments?['fat_100g'] as num?)?.toDouble();
              double? satFatG = (nutriments?['saturated-fat_100g'] as num?)?.toDouble();
              double? saltG = (nutriments?['salt_100g'] as num?)?.toDouble() ??
                  ((nutriments?['sodium_100g'] as num?)?.toDouble() != null
                      ? ((nutriments!['sodium_100g'] as num).toDouble() * 2.5)
                      : null);
              double? fiberG = (nutriments?['fiber_100g'] as num?)?.toDouble();
              double? proteinG = (nutriments?['proteins_100g'] as num?)?.toDouble();

              // Extract additives (from tags and text)
              final rawAddTags = (product['additives_tags'] as List<dynamic>?) ?? [];
              final additives = <AdditiveFact>[];
              for (final tag in rawAddTags) {
                final code = tag.toString().replaceAll('en:', '').trim();
                final risk = AdditiveDatabase.getRiskForCode(code);
                final name = AdditiveDatabase.getNameForCode(code);
                additives.add(AdditiveFact(code: code.toUpperCase(), name: name, risk: risk));
              }
              if (ingredients.isNotEmpty) {
                final textAdditives = AdditiveDatabase.extractAdditives(ingredients);
                for (final a in textAdditives) {
                  if (!additives.any((existing) =>
                      (a.code.isNotEmpty && existing.code == a.code) ||
                      existing.name.toLowerCase() == a.name.toLowerCase())) {
                    additives.add(a);
                  }
                }
              }

              // Extract NOVA and serving size
              final novaGroup = (product['nova_group'] as num?)?.toInt();
              final servingQuantity = (product['serving_quantity'] as num?)?.toDouble();

              // Extract organic certification
              final labels = (product['labels_tags'] as List<dynamic>?)?.map((e) => e.toString().toLowerCase()).toList() ?? [];
              final categories = (product['categories_tags'] as List<dynamic>?)?.map((e) => e.toString().toLowerCase()).toList() ?? [];
              final isOrganic = labels.any((l) => l.contains('organic') || l.contains('bio')) ||
                  categories.any((c) => c.contains('organic') || c.contains('bio'));

              final nameLow = fullDisplay.toLowerCase();
              final isBeverage = categories.any((c) =>
                  c.contains('beverage') ||
                  c.contains('drink') ||
                  c.contains('boisson') ||
                  c.contains('bebida') ||
                  c.contains('juice') ||
                  c.contains('soda') ||
                  c.contains('cola') ||
                  c.contains('coke') ||
                  c.contains('water')) ||
                  nameLow.contains('coca') ||
                  nameLow.contains('cola') ||
                  nameLow.contains('coke') ||
                  nameLow.contains('pepsi') ||
                  nameLow.contains('soda') ||
                  nameLow.contains('sprite') ||
                  nameLow.contains('fanta') ||
                  nameLow.contains('drink') ||
                  nameLow.contains('juice') ||
                  nameLow.contains('beverage') ||
                  nameLow.contains('water') ||
                  nameLow.contains('tea');

              final cat = isCosmetic
                  ? ProductCategory.cosmetic
                  : (isBeverage ? ProductCategory.beverage : ProductCategory.food);

              final facts = ProductFacts(
                name: fullDisplay,
                brand: brand,
                barcode: barcode,
                imageUrl: imageUrl.isNotEmpty ? imageUrl : null,
                category: cat,
                nutrition: NutritionPer100(
                  kcal: kcal,
                  carbsG: carbsG,
                  sugarG: sugarG,
                  fatG: fatG,
                  satFatG: satFatG,
                  saltG: saltG,
                  fiberG: fiberG,
                  proteinG: proteinG,
                ),
                servingSizeG: servingQuantity,
                additives: additives,
                cosmeticIngredients: isCosmetic
                    ? ingredients
                        .split(RegExp(r'[,;]'))
                        .map((s) => CosmeticDatabase.evaluateIngredient(s.trim()))
                        .toList()
                    : const [],
                novaGroup: novaGroup,
                isOrganic: isOrganic,
                sources: {
                  'name': FactSource.database,
                  'ingredients': FactSource.database,
                  if (nutriments != null) 'nutrition': FactSource.label,
                },
              );

              final verdict = isCosmetic
                  ? ScoringService.scoreCosmetic(facts)
                  : ScoringService.scoreFood(facts);

              return {
                'found': true,
                'name': fullDisplay,
                'brand': brand,
                'imageUrl': imageUrl.isNotEmpty ? imageUrl : null,
                'barcode': barcode,
                'source': 'OFF_API',
                'ingredients': ingredients,
                'product_facts': facts,
                'product_verdict': verdict,
                'result': ScoringService.computeScore(
                  productName: fullDisplay,
                  brand: brand,
                  ingredients: ingredients,
                  sugarG: sugarG,
                  satFatG: satFatG,
                  sodiumMg: saltG != null ? (saltG / 2.5) * 1000 : null,
                  calories: kcal?.round(),
                  isCosmetic: isCosmetic,
                ),
              };
            }
          }
        }
      } catch (e) {
        debugPrint('OpenFacts host $baseUrl error: $e');
      }
    }
    return null;
  }

  /// Query Brocade.io (Free barcode DB)
  static Future<Map<String, dynamic>?> _tryBrocade(String barcode) async {
    final response = await _timedHttpGet(
      Uri.parse('https://brocade.io/api/items/$barcode'),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final rawName = data['name']?.toString().trim() ?? '';
      final imageUrl = data['image']?.toString();
      if (isValidProductName(rawName, barcode)) {
        return {
          'found': true,
          'name': cleanProductName(rawName, barcode: barcode),
          'barcode': barcode,
          'source': 'Brocade',
          'imageUrl': imageUrl,
        };
      }
    }
    return null;
  }

  /// Query UPCitemdb Public Tier
  static Future<Map<String, dynamic>?> _tryUpcItemDb(String barcode) async {
    final response = await _timedHttpGet(
      Uri.parse('https://api.upcitemdb.com/prod/trial/lookup?upc=$barcode'),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final items = data['items'] as List?;
      if (items != null && items.isNotEmpty) {
        final rawName = items[0]['title']?.toString().trim() ?? '';
        final brand = items[0]['brand']?.toString().trim() ?? '';
        final description = items[0]['description']?.toString().trim() ?? '';
        final images = items[0]['images'] as List?;
        String? imageUrl;
        if (images != null && images.isNotEmpty) {
          imageUrl = images[0].toString();
        }

        if (isValidProductName(rawName, barcode)) {
          final cleanedName = cleanProductName(rawName, barcode: barcode);
          return {
            'found': true,
            'name': cleanedName,
            'brand': brand,
            'barcode': barcode,
            'source': 'UPCitemdb',
            'imageUrl': imageUrl,
            if (description.isNotEmpty) 'description': description,
          };
        }
      }
    }
    return null;
  }

  /// Silent Web Scraper Fallback using DuckDuckGo HTML (Strictly Sanitized)
  static Future<Map<String, dynamic>?> _tryDuckDuckGoScraper(String barcode, bool isCosmetic) async {
    final query = isCosmetic ? '"$barcode" cosmetic skincare product' : '"$barcode" product';
    final response = await _timedHttpGet(
      Uri.parse('https://html.duckduckgo.com/html/?q=${Uri.encodeComponent(query)}'),
      headers: {
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
      },
    );

    if (response.statusCode == 200) {
      final html = response.body;
      // 1. Try result titles first (much cleaner than snippets)
      final titleMatches =
          RegExp(r'<a[^>]*class="result__a"[^>]*>(.*?)</a>', dotAll: true)
              .allMatches(html);
      for (final match in titleMatches) {
        final rawTitle = match.group(1) ?? '';
        final candidate = cleanProductName(rawTitle, barcode: barcode);
        if (isValidProductName(candidate, barcode)) {
          return {
            'found': true,
            'name': candidate,
            'barcode': barcode,
            'source': 'DuckDuckGo_Scraper',
          };
        }
      }

      // 2. Fall back to snippets if titles didn't yield a valid product name
      final snippetMatches =
          RegExp(r'<a class="result__snippet[^>]*>(.*?)</a>', dotAll: true)
              .allMatches(html);
      for (final match in snippetMatches) {
        final rawSnippet = match.group(1) ?? '';
        final text = cleanProductName(rawSnippet, barcode: barcode);
        final parts = text.split(RegExp(r'[|:;\-–—]'));
        for (final part in parts) {
          final candidate = cleanProductName(part, barcode: barcode);
          if (isValidProductName(candidate, barcode) && candidate.length <= 90) {
            return {
              'found': true,
              'name': candidate,
              'barcode': barcode,
              'source': 'DuckDuckGo_Scraper',
            };
          }
        }
      }
    }
    return null;
  }

  /// Go-UPC Web Scraper (Over 1 Billion Items, Free via scraping)
  /// Always queries the pure numeric barcode so Go-UPC never returns HTTP 400.
  static Future<Map<String, dynamic>?> _tryGoUpcScraper(String barcode, {bool isCosmetic = false}) async {
    final pureBarcode = barcode.replaceAll(RegExp(r'[^\d]'), '');
    if (pureBarcode.isEmpty) return null;

    final response = await _timedHttpGet(
      Uri.parse('https://go-upc.com/search?q=$pureBarcode'),
      headers: {
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
      },
    );

    if (response.statusCode == 200) {
      final html = response.body;
      final h1Match = RegExp(
            r'<h1[^>]*class="product-name"[^>]*>(.*?)<\/h1>',
            caseSensitive: false,
            dotAll: true,
          ).firstMatch(html) ??
          RegExp(r'<h1[^>]*>(.*?)<\/h1>', caseSensitive: false, dotAll: true)
              .firstMatch(html);

      if (h1Match != null) {
        final rawName = h1Match.group(1) ?? '';
        final cleanedName = cleanProductName(rawName, barcode: pureBarcode);

        if (isValidProductName(cleanedName, pureBarcode)) {
          // Extract optional image URL
          String? imageUrl;
          final imgMatch = RegExp(
            r'<figure[^>]*class="product-image[^"]*"[^>]*>\s*<img[^>]*src="([^"]+)"',
            caseSensitive: false,
            dotAll: true,
          ).firstMatch(html);
          if (imgMatch != null) {
            final src = imgMatch.group(1)?.trim() ?? '';
            if (src.startsWith('http')) {
              imageUrl = src;
            }
          }

          // Extract optional Brand from metadata table
          String brand = '';
          final brandMatch = RegExp(
            r'<td[^>]*>\s*Brand\s*<\/td>\s*<td[^>]*>(.*?)<\/td>',
            caseSensitive: false,
            dotAll: true,
          ).firstMatch(html);
          if (brandMatch != null) {
            brand = cleanProductName(brandMatch.group(1) ?? '');
          }

          // Extract optional Ingredients list
          String ingredients = '';
          final ingMatch = RegExp(
            r'<h2[^>]*>\s*Ingredients\s*<\/h2>\s*<span[^>]*>(.*?)<\/span>',
            caseSensitive: false,
            dotAll: true,
          ).firstMatch(html);
          if (ingMatch != null) {
            ingredients = cleanProductName(ingMatch.group(1) ?? '');
          }

          // Extract optional Description
          String description = '';
          final descMatch = RegExp(
            r'<h2[^>]*>\s*Description\s*<\/h2>\s*<span[^>]*>(.*?)<\/span>',
            caseSensitive: false,
            dotAll: true,
          ).firstMatch(html);
          if (descMatch != null) {
            description = cleanProductName(descMatch.group(1) ?? '');
          }

          ProductFacts? facts;
          ProductVerdict? verdict;
          if (ingredients.isNotEmpty) {
            final computed = ScoringService.computeScore(
              productName: cleanedName,
              brand: brand,
              ingredients: ingredients,
              isCosmetic: isCosmetic,
            );
            facts = computed['product_facts'] as ProductFacts?;
            verdict = computed['product_verdict'] as ProductVerdict?;
          }

          return {
            'found': true,
            'name': cleanedName,
            'brand': brand,
            'barcode': barcode,
            'source': 'GoUpc_Scraper',
            if (imageUrl != null) 'imageUrl': imageUrl,
            if (ingredients.isNotEmpty) 'ingredients': ingredients,
            if (description.isNotEmpty) 'description': description,
            if (facts != null) 'product_facts': facts,
            if (verdict != null) 'product_verdict': verdict,
          };
        }
      }
    }
    return null;
  }

  /// DeepSeek Web Search API Product Extractor (Live Web Intelligence)
  static Future<Map<String, dynamic>?> _tryDeepSeekSearch(String barcode, bool isCosmetic) async {
    final category = isCosmetic ? 'cosmetics ingredients' : 'grocery product ingredients';
    final query = 'barcode $barcode $category';

    try {
      final searchResults = await AiGateway.search(
        query: query,
        count: 5,
        timeout: const Duration(seconds: 8),
      );

      if (searchResults.isNotEmpty) {
        final combinedText = searchResults.take(4).map((r) {
          final title = r['title'] ?? '';
          final snippet = r['snippet'] ?? '';
          final summary = r['summary'] ?? '';
          return 'Title: $title\nSnippet: $snippet\nSummary: $summary';
        }).join('\n---\n');

        final prompt = '''
You are an expert product database bot.
I searched the web for barcode: "$barcode".
Here are the live search results:
$combinedText

Based on these results:
1. Extract the EXACT product name and brand.
2. If available, extract the exact ingredients text.
3. If the results do not identify the product, return {"found": false}.

You must output ONLY valid JSON in this exact schema:
{
  "found": true,
  "name": "Exact Product Name",
  "brand": "Brand Name",
  "ingredients": "Extracted ingredients or empty string"
}
''';

        try {
          final contentRaw = await AiGateway.complete(
            kind: 'lookup',
            messages: [
              {'role': 'system', 'content': 'You are a product database extractor. Output JSON only.'},
              {'role': 'user', 'content': prompt}
            ],
            timeout: const Duration(seconds: 10),
          );

          String cleanContent = contentRaw.trim();
          if (cleanContent.startsWith('```')) {
            cleanContent = cleanContent.replaceFirst(RegExp(r'^```(?:json)?\n?'), '');
            if (cleanContent.endsWith('```')) {
              cleanContent = cleanContent.substring(0, cleanContent.length - 3).trim();
            }
          }
          final jsonStart = cleanContent.indexOf('{');
          final jsonEnd = cleanContent.lastIndexOf('}');
          if (jsonStart != -1 && jsonEnd != -1 && jsonEnd > jsonStart) {
            cleanContent = cleanContent.substring(jsonStart, jsonEnd + 1);
            final data = jsonDecode(cleanContent) as Map<String, dynamic>;
            if (data['found'] == true) {
              final rawName = data['name']?.toString() ?? '';
              if (isValidProductName(rawName, barcode)) {
                final cleanName = cleanProductName(rawName, barcode: barcode);
                final brand = data['brand']?.toString() ?? '';
                final ingredients = data['ingredients']?.toString() ?? '';
                final computed = ScoringService.computeScore(
                  productName: cleanName,
                  brand: brand,
                  ingredients: ingredients,
                );
                return {
                  'found': true,
                  'name': cleanName,
                  'brand': brand,
                  'barcode': barcode,
                  'ingredients': ingredients,
                  'source': 'DeepSeek_Search_API',
                  'product_facts': computed['product_facts'],
                  'product_verdict': computed['product_verdict'],
                  'result': computed,
                };
              }
            }
          }
        } catch (e) {
          debugPrint('ProductLookupService DeepSeek AI parsing error: $e');
        }
      }
    } catch (e) {
      debugPrint('DeepSeek Search Extractor error: $e');
    }
    return null;
  }

  /// Search OpenFoodFacts / OpenBeautyFacts for a real front product packshot URL.
  static Future<String?> findProductImage(
    String productName, {
    bool isCosmetic = false,
  }) async {
    final clean = productName.trim();
    if (clean.length < 2) return null;
    final hosts = isCosmetic
        ? const ['https://world.openbeautyfacts.org', 'https://world.openfoodfacts.org']
        : const ['https://world.openfoodfacts.org', 'https://world.openbeautyfacts.org'];
    for (final host in hosts) {
      try {
        final uri = Uri.parse('$host/cgi/search.pl').replace(
          queryParameters: {
            'search_terms': clean,
            'search_simple': '1',
            'action': 'process',
            'json': '1',
            'page_size': '4',
            'fields': 'image_front_small_url,image_front_url,image_url',
          },
        );
        final res = await _timedHttpGet(
          uri,
          headers: const {'User-Agent': 'yuckApp/7.0 (Android) zyad1-dev'},
        );
        if (res.statusCode == 200) {
          final json = jsonDecode(res.body);
          if (json is Map && json['products'] is List) {
            for (final p in (json['products'] as List)) {
              if (p is! Map) continue;
              final raw = (p['image_front_url'] ??
                      p['image_front_small_url'] ??
                      p['image_url'])
                  ?.toString()
                  .trim();
              if (raw != null && raw.startsWith('http')) {
                return raw;
              }
            }
          }
        }
      } catch (e) {
        debugPrint('ProductLookupService.findProductImage error ($host): $e');
      }
    }
    return null;
  }

  /// Cache verified new product info insert-only via authenticated ai-proxy RPC
  /// (never overwrites existing products and never writes directly from client).
  static Future<void> _cacheToSupabase(String barcode, Map<String, dynamic> productData) async {
    final rawName = productData['name']?.toString() ?? '';
    if (!isValidProductName(rawName, barcode)) return;
    await AiGateway.cacheProduct(
      barcode: barcode,
      name: cleanProductName(rawName, barcode: barcode),
      brand: productData['brand']?.toString() ?? '',
      ingredients: productData['ingredients']?.toString() ?? '',
    );
  }

  /// Deprecated direct client JSONB write — server RLS locks public.products to SELECT-only
  /// for clients to prevent global cache poisoning.
  static Future<void> cacheAIAnalysisToSupabase(
    String barcode,
    Map<String, dynamic> aiAnalysis, {
    String? productName,
  }) async {
    final candidateName = productName ?? aiAnalysis['product_name']?.toString() ?? '';
    if (!isValidProductName(candidateName, barcode)) return;
    await AiGateway.cacheProduct(
      barcode: barcode,
      name: cleanProductName(candidateName, barcode: barcode),
    );
  }

  static bool isBarcode(String text) {
    final cleaned = text.trim();
    if (cleaned.length < 8 || cleaned.length > 14) return false;
    return RegExp(r'^\d+$').hasMatch(cleaned);
  }
}
