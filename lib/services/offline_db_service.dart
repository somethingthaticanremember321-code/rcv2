/// offline_db_service.dart — Local SQLite product database
///
/// Downloads and decompresses the pre-built product database on first launch,
/// then provides fast barcode lookups (~2ms per query).
library;

import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'scoring_service.dart';
import '../models/product_facts.dart';
import '../models/product_verdict.dart';
import '../data/additive_risk.dart';
import '../providers/user_provider.dart';

/// State of background offline database download and initialization.
class DbProgressState {
  final bool isReady;
  final double progress;
  final String message;

  const DbProgressState({
    required this.isReady,
    this.progress = 0.0,
    this.message = '',
  });
}

final dbProgressProvider = StateProvider<DbProgressState>((ref) {
  return DbProgressState(
    isReady: OfflineDBService.isReady,
    progress: OfflineDBService.isReady ? 1.0 : 0.0,
  );
});

class OfflineDBService {
  static Database? _db;
  static Database? _writableDb;
  static bool _isInitializing = false;
  static const String writableDbName = "user_data.db";

  // TODO: Replace with your actual hosted URL after running build_product_db.py
  static const String _dbDownloadUrl =
      'https://your-hosting.com/products.db.gz';

  static const String _dbFileName = 'products.db';
  static const String _gzFileName = 'products.db.gz';

  /// True when the local writable SQLite DB (`user_products` & chat history) is open.
  static bool get isReady => _writableDb != null;

  /// True when the pre-built catalog `products.db` is downloaded and open.
  static bool get isCatalogReady => _db != null;

  /// Initialize the database. Returns a progress stream (0.0 to 1.0).
  /// If DB already exists locally, opens it instantly.
  static Future<void> initialize({
    void Function(double progress, String message)? onProgress,
  }) async {
    if (_db != null) return;
    if (_isInitializing) return;
    _isInitializing = true;

    try {
      final dir = await getApplicationDocumentsDirectory();
      final dbPath = '${dir.path}/$_dbFileName';
      final dbFile = File(dbPath);

      if (await dbFile.exists()) {
        // DB already downloaded, just open it
        onProgress?.call(0.9, 'Opening database...');
        _db = await openDatabase(dbPath, readOnly: true);
        await _initWritableDb();
        onProgress?.call(1.0, 'Ready!');
        debugPrint('OfflineDB: Opened existing database');
      } else if (_dbDownloadUrl.trim().isEmpty ||
          _dbDownloadUrl.contains('your-hosting.com')) {
        // Remote product catalog URL not configured — skip untrusted download cleanly
        // and still initialize writable local SQLite DB for dietitian chat & user products.
        await _initWritableDb();
        onProgress?.call(1.0, 'Ready!');
        debugPrint('OfflineDB: No valid remote DB URL configured; initialized writable DB only.');
      } else {
        // Download and decompress
        await _downloadAndExtract(dir.path, onProgress);
        _db = await openDatabase(dbPath, readOnly: true);
        await _initWritableDb();
        onProgress?.call(1.0, 'Ready!');
        debugPrint('OfflineDB: Downloaded and opened database');
      }
    } catch (e) {
      debugPrint('OfflineDB: Initialization error: $e');
      rethrow;
    } finally {
      _isInitializing = false;
    }
  }

  /// Download the compressed DB and extract it.
  static Future<void> _downloadAndExtract(
    String dirPath,
    void Function(double progress, String message)? onProgress,
  ) async {
    final gzPath = '$dirPath/$_gzFileName';
    final dbPath = '$dirPath/$_dbFileName';

    onProgress?.call(0.0, 'Downloading product database...');

    // Download
    final request = http.Request('GET', Uri.parse(_dbDownloadUrl));
    final response = await http.Client().send(request);
    final totalBytes = response.contentLength ?? 0;
    int receivedBytes = 0;

    final gzFile = File(gzPath);
    final sink = gzFile.openWrite();

    await for (final chunk in response.stream) {
      sink.add(chunk);
      receivedBytes += chunk.length;
      if (totalBytes > 0) {
        final downloadProgress = receivedBytes / totalBytes;
        onProgress?.call(
          downloadProgress * 0.7, // Download is 70% of total progress
          'Downloading... ${(downloadProgress * 100).toInt()}%',
        );
      }
    }
    await sink.close();

    // Decompress
    onProgress?.call(0.7, 'Preparing database...');
    await compute(_decompressInIsolate, {
      'gzPath': gzPath,
      'dbPath': dbPath,
    });

    onProgress?.call(0.9, 'Almost ready...');

    // Clean up compressed file
    try {
      await gzFile.delete();
    } catch (_) {}
  }

  /// Run decompression in a separate isolate to avoid UI jank.
  static Future<void> _decompressInIsolate(Map<String, String> paths) async {
    final gzFile = File(paths['gzPath']!);
    final dbFile = File(paths['dbPath']!);

    final gzBytes = await gzFile.readAsBytes();
    final decompressed = gzip.decode(gzBytes);
    await dbFile.writeAsBytes(decompressed);
  }

  /// Look up a product by barcode. Returns null if not found.
  static Future<Map<String, dynamic>?> lookupBarcode(String barcode) async {
    if (_db == null) return null;

    try {
      final results = await _db!.query(
        'products',
        where: 'barcode = ?',
        whereArgs: [barcode],
        limit: 1,
      );

      if (results.isEmpty) return null;

      final row = results.first;

      // Parse flags from JSON string
      try {
        final flagsStr = row['flags'] as String?;
        if (flagsStr != null && flagsStr.isNotEmpty) {
          jsonDecode(flagsStr);
        }
      } catch (_) {}

      final calories = (row['calories'] as int?) ?? 0;
      final sugarG = (row['sugar_g'] as num?)?.toDouble();
      final satFatG = (row['sat_fat_g'] as num?)?.toDouble();
      final sodiumMg = (row['sodium_mg'] as num?)?.toDouble();
      final saltG = sodiumMg != null ? (sodiumMg / 1000.0) * 2.5 : null;
      final ingredients = row['ingredients'] as String? ?? '';
      final additives = AdditiveDatabase.extractAdditives(ingredients);

      final computed = ScoringService.computeScore(
        productName: row['name'] as String? ?? 'Unknown',
        brand: row['brand'] as String?,
        ingredients: ingredients,
        sugarG: sugarG,
        satFatG: satFatG,
        sodiumMg: sodiumMg,
        calories: calories,
      );

      final facts = computed['product_facts'] as ProductFacts? ??
          ProductFacts(
            name: row['name'] as String? ?? 'Unknown',
            brand: row['brand'] as String? ?? '',
            barcode: barcode,
            category: ProductCategory.food,
            nutrition: NutritionPer100(
              kcal: calories > 0 ? calories.toDouble() : null,
              carbsG: (row['carbs'] as num?)?.toDouble() ?? (row['carbohydrates'] as num?)?.toDouble(),
              sugarG: sugarG,
              fatG: (row['fat'] as num?)?.toDouble(),
              satFatG: satFatG,
              saltG: saltG,
            ),
            additives: additives,
            novaGroup: additives.isNotEmpty ? 4 : 1,
            sources: {
              'name': FactSource.database,
              if (ingredients.isNotEmpty) 'ingredients': FactSource.database,
              if (calories > 0 || sugarG != null || satFatG != null || sodiumMg != null)
                'nutrition': FactSource.database,
            },
          );

      final verdict = computed['product_verdict'] as ProductVerdict? ??
          ScoringService.scoreFood(facts);

      return {
        'found': true,
        'source': 'OfflineDB',
        'name': row['name'] as String? ?? 'Unknown',
        'brand': row['brand'] as String? ?? '',
        'barcode': barcode,
        'ingredients': ingredients,
        'sugar_g': sugarG,
        'sat_fat_g': satFatG,
        'sodium_mg': sodiumMg,
        'calories': calories,
        'product_facts': facts,
        'product_verdict': verdict,
        'result': computed,
      };
    } catch (e) {
      debugPrint('OfflineDB: Lookup error for $barcode: $e');
      return null;
    }
  }

  /// Get recommendations based on health profile.
  static Future<List<Map<String, dynamic>>> getProfileRecommendations(HealthProfile profile) async {
    if (_db == null) return [];

    String whereClause = 'score >= 7.0';

    switch (profile) {
      case HealthProfile.diabetes:
        whereClause += ' AND sugar_g < 5.0';
        break;
      case HealthProfile.wellness:
        whereClause += " AND (flags IS NULL OR flags = '[]' OR flags = '')";
        break;
      case HealthProfile.physicality:
        whereClause += ' AND score >= 8.5';
        break;
      case HealthProfile.weight:
        whereClause += ' AND sat_fat_g < 2.0';
        break;
    }

    try {
      final results = await _db!.query(
        'products',
        where: whereClause,
        limit: 50,
      );

      final list = results.toList()..shuffle();
      final subset = list.take(10).toList();

      return subset.map((row) {
        return {
          'barcode': row['barcode'] as String,
          'name': row['name'] as String? ?? 'Unknown',
          'brand': row['brand'] as String? ?? '',
          'score': (row['score'] as num?)?.toDouble() ?? 5.0,
        };
      }).toList();
    } catch (e) {
      debugPrint('OfflineDB: Recommendations error: $e');
      return [];
    }
  }

  /// Search products by name or brand in the pre-built DB and user contributions.
  static Future<List<Map<String, dynamic>>> searchProducts(
    String query, {
    int limit = 20,
  }) async {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return [];

    final results = <Map<String, dynamic>>[];
    final seenBarcodes = <String>{};

    // 1. Search user_products in writableDb first
    if (_writableDb != null) {
      try {
        final userMatches = await _writableDb!.query(
          'user_products',
          where: 'product_name LIKE ?',
          whereArgs: ['%$cleanQuery%'],
          limit: limit,
        );
        for (final row in userMatches) {
          final barcode = row['barcode'] as String? ?? '';
          if (barcode.isNotEmpty && seenBarcodes.add(barcode)) {
            results.add({
              'barcode': barcode,
              'name': row['product_name'] as String? ?? 'Unknown',
              'brand': '',
              'image_path': row['image_path'] as String?,
              'is_user_product': true,
            });
          }
        }
      } catch (e) {
        debugPrint('OfflineDB: user_products search error: $e');
      }
    }

    // 2. Search products in pre-built DB
    if (_db != null && results.length < limit) {
      try {
        final remainingLimit = limit - results.length;
        final dbMatches = await _db!.query(
          'products',
          where: 'name LIKE ? OR brand LIKE ?',
          whereArgs: ['%$cleanQuery%', '%$cleanQuery%'],
          limit: remainingLimit,
        );
        for (final row in dbMatches) {
          final barcode = row['barcode'] as String? ?? '';
          if (barcode.isNotEmpty && seenBarcodes.add(barcode)) {
            results.add({
              'barcode': barcode,
              'name': row['name'] as String? ?? 'Unknown',
              'brand': row['brand'] as String? ?? '',
              'score': (row['score'] as num?)?.toDouble(),
              'is_user_product': false,
            });
          }
        }
      } catch (e) {
        debugPrint('OfflineDB: products search error: $e');
      }
    }

    return results;
  }

  /// Get database stats for display.
  static Future<Map<String, dynamic>> getStats() async {
    if (_db == null) return {'ready': false};

    final countResult = await _db!.rawQuery('SELECT COUNT(*) as cnt FROM products');
    final count = (countResult.first['cnt'] as int?) ?? 0;

    return {
      'ready': true,
      'productCount': count,
    };
  }

  /// Close the database.
  static Future<void> close() async {
    await _db?.close();
    _db = null;
    await _writableDb?.close();
    _writableDb = null;
  }

  /// Initialize the writable database for user cache and contributions
  static Future<void> _initWritableDb() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final writableDbPath = '${docsDir.path}/$writableDbName';

    _writableDb = await openDatabase(
      writableDbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE user_products (
            barcode TEXT PRIMARY KEY,
            product_name TEXT,
            ingredients_text TEXT,
            image_path TEXT,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP
          )
        ''');

        await db.execute('''
          CREATE TABLE roasts (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            barcode TEXT NOT NULL,
            profile TEXT NOT NULL,
            roast_json TEXT NOT NULL,
            UNIQUE(barcode, profile)
          )
        ''');

        await db.execute('''
          CREATE TABLE dietitian_messages (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            role TEXT NOT NULL,
            content TEXT NOT NULL,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP
          )
        ''');
      },
    );
  }

  // ==========================================
  // DIETITIAN CHAT HISTORY METHODS
  // ==========================================

  /// Get dietitian chat history
  static Future<List<Map<String, dynamic>>> getDietitianMessages() async {
    if (_writableDb == null) return [];
    try {
      final res = await _writableDb!.query(
        'dietitian_messages',
        orderBy: 'created_at ASC',
      );
      return res;
    } catch (e) {
      debugPrint("Error fetching dietitian messages: $e");
      return [];
    }
  }

  /// Save a dietitian message
  static Future<void> saveDietitianMessage(String role, String content) async {
    if (_writableDb == null) return;
    try {
      await _writableDb!.insert(
        'dietitian_messages',
        {
          'role': role,
          'content': content,
        },
      );
    } catch (e) {
      debugPrint("Error saving dietitian message: $e");
    }
  }

  /// Clear dietitian chat history
  static Future<void> clearDietitianMessages() async {
    if (_writableDb == null) return;
    try {
      await _writableDb!.delete('dietitian_messages');
    } catch (e) {
      debugPrint("Error clearing dietitian messages: $e");
    }
  }

  // ==========================================
  // WRITABLE CACHE METHODS
  // ==========================================

  static String _buildRoastProfileKey(
    HealthProfile profile, {
    bool isCosmetic = false,
    String skinType = 'Normal',
    String language = 'en',
  }) {
    final modeKey = isCosmetic ? 'cosmetic_$skinType' : 'food_${profile.name}';
    return '${modeKey}_$language';
  }

  /// Get a cached AI roast for a specific barcode, mode, profile/skinType, and language
  static Future<Map<String, dynamic>?> getRoast(
    String barcode,
    HealthProfile profile, {
    bool isCosmetic = false,
    String skinType = 'Normal',
    String language = 'en',
  }) async {
    if (_writableDb == null) return null;
    try {
      final profileKey = _buildRoastProfileKey(
        profile,
        isCosmetic: isCosmetic,
        skinType: skinType,
        language: language,
      );
      final res = await _writableDb!.query(
        'roasts',
        where: 'barcode = ? AND profile = ?',
        whereArgs: [barcode, profileKey],
      );
      if (res.isNotEmpty) {
        final jsonStr = res.first['roast_json'] as String;
        return jsonDecode(jsonStr);
      }
    } catch (e) {
      debugPrint("Error fetching cached roast: $e");
    }
    return null;
  }

  /// Save an AI roast to the cache isolated by mode, profile/skinType, and language
  static Future<void> saveRoast(
    String barcode,
    HealthProfile profile,
    Map<String, dynamic> roastJson, {
    bool isCosmetic = false,
    String skinType = 'Normal',
    String language = 'en',
  }) async {
    if (_writableDb == null) return;
    try {
      final profileKey = _buildRoastProfileKey(
        profile,
        isCosmetic: isCosmetic,
        skinType: skinType,
        language: language,
      );
      await _writableDb!.insert(
        'roasts',
        {
          'barcode': barcode,
          'profile': profileKey,
          'roast_json': jsonEncode(roastJson),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      debugPrint("Error caching roast: $e");
    }
  }

  /// Get a user-contributed product
  static Future<Map<String, dynamic>?> getUserProduct(String barcode) async {
    if (_writableDb == null) return null;
    try {
      final res = await _writableDb!.query(
        'user_products',
        where: 'barcode = ?',
        whereArgs: [barcode],
      );
      if (res.isNotEmpty) return res.first;
    } catch (e) {
      debugPrint("Error fetching user product: $e");
    }
    return null;
  }

  /// Delete a poisoned or invalid user-contributed product
  static Future<void> deleteUserProduct(String barcode) async {
    if (_writableDb == null) return;
    try {
      await _writableDb!.delete(
        'user_products',
        where: 'barcode = ?',
        whereArgs: [barcode],
      );
    } catch (e) {
      debugPrint("Error deleting user product: $e");
    }
  }

  /// Save a newly scanned user product
  static Future<void> saveUserProduct(String barcode, String name, String ingredients, {String? imagePath}) async {
    if (_writableDb == null) return;
    try {
      await _writableDb!.insert(
        'user_products',
        {
          'barcode': barcode,
          'product_name': name,
          'ingredients_text': ingredients,
          'image_path': imagePath ?? '',
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      debugPrint("Error saving user product: $e");
    }
  }
}
