import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import '../models/product_facts.dart';

class LabelOcrResult {
  final String rawText;
  final String? ingredients;
  final NutritionPer100? nutrition;
  final bool hasData;
  final bool hasCrucialDetails;

  const LabelOcrResult({
    required this.rawText,
    this.ingredients,
    this.nutrition,
    this.hasData = false,
    this.hasCrucialDetails = false,
  });
}

/// Service that captures photos of back nutrition labels & ingredients
/// and extracts factual data using on-device Google ML Kit Text Recognition.
class LabelOcrService {
  static final ImagePicker _picker = ImagePicker();

  /// Captures a photo using the device's native camera app (or gallery) and runs OCR.
  static Future<LabelOcrResult?> captureAndExtract({
    ImageSource source = ImageSource.camera,
    bool isCosmetic = false,
  }) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 92,
      );

      if (file == null) return null;
      return await extractFromXFile(file, isCosmetic: isCosmetic);
    } catch (e) {
      debugPrint('LabelOcrService capture error: $e');
      return null;
    }
  }

  /// Runs OCR on an already picked image file.
  static Future<LabelOcrResult?> extractFromXFile(
    XFile file, {
    bool isCosmetic = false,
  }) async {
    try {
      final inputImage = InputImage.fromFilePath(file.path);
      final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

      try {
        final recognizedText = await textRecognizer.processImage(inputImage);
        final fullText = recognizedText.text.trim();

        if (fullText.isEmpty) {
          return const LabelOcrResult(
            rawText: '',
            hasData: false,
            hasCrucialDetails: false,
          );
        }

        return parseLabelText(fullText, isCosmetic: isCosmetic);
      } finally {
        await textRecognizer.close();
      }
    } catch (e) {
      debugPrint('LabelOcrService extraction error: $e');
      return null;
    }
  }

  /// Normalizes Eastern Arabic numerals and Arabic separators to Western standard
  static String normalizeNumerals(String input) {
    const arabicToWestern = {
      '٠': '0', '١': '1', '٢': '2', '٣': '3', '٤': '4',
      '٥': '5', '٦': '6', '٧': '7', '٨': '8', '٩': '9',
      '،': ',', '٫': '.',
    };
    var result = input;
    arabicToWestern.forEach((ar, en) {
      result = result.replaceAll(ar, en);
    });
    return result;
  }

  /// Parses raw OCR text into structured nutrition macros and ingredient lists.
  static LabelOcrResult parseLabelText(String raw, {bool isCosmetic = false}) {
    final normalized = normalizeNumerals(raw);
    final lower = normalized.toLowerCase();

    // 1. Extract ingredients section if present (supports English, Spanish, Turkish, Arabic)
    String? extractedIngredients;
    final ingMatch = RegExp(
      r'(ingredients|ingr[eé]dients|ingredientes|i[çc]indekiler|المكونات|المحتويات)[\s:\-]+(.+?)(?=(\n\n|\bcontains\b|\ballergens\b|\bmanufactured\b|\bdistributed\b|\bيحتوي\b|$))',
      dotAll: true,
      caseSensitive: false,
    ).firstMatch(normalized);

    if (ingMatch != null) {
      extractedIngredients = ingMatch.group(2)?.replaceAll('\n', ' ').trim();
    } else {
      // If no explicit header, look for comma-separated list
      final lines = normalized.split('\n').where((l) => l.contains(',') && l.length > 25).toList();
      if (lines.isNotEmpty) {
        extractedIngredients = lines.join(' ');
      }
    }

    // 2. Extract macros using multilingual regex patterns
    double? parseMetric(List<String> patterns) {
      for (final p in patterns) {
        final match = RegExp(p, caseSensitive: false).firstMatch(lower);
        if (match != null && match.groupCount >= 1) {
          final valStr = match.group(1)?.replaceAll(',', '.');
          final parsed = double.tryParse(valStr ?? '');
          if (parsed != null) return parsed;
        }
      }
      return null;
    }

    final calories = parseMetric([
      r'calories[\s:\-]+(\d+)',
      r'energy[\s:\-]+(\d+)\s*kcal',
      r'(\d+)\s*kcal',
      r'kalori[\s:\-]+(\d+)',
      r'enerji[\s:\-]+(\d+)',
      r'سعرات[\s:\-]+(\d+)',
      r'طاقة[\s:\-]+(\d+)',
      r'(\d+)\s*سعرة',
    ]);

    final fat = parseMetric([
      r'total fat[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'fat[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'grasas[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'ya[gğ][\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'دهون[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'إجمالي الدهون[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'دهون[\s:\-]+(\d+(?:\.\d+)?)',
    ]);

    final satFat = parseMetric([
      r'saturated fat[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'sat fat[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'saturadas[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'doymu[sş]\s*ya[gğ][\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'مشبعة[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'دهون مشبعة[\s:\-]+(\d+(?:\.\d+)?)',
    ]);

    final sugar = parseMetric([
      r'total sugars[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'added sugars[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'sugars[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'sugar[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'az[uú]cares[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'[sş]eker[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'سكر[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'سكريات[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'سكر[\s:\-]+(\d+(?:\.\d+)?)',
    ]);

    final sodium = parseMetric([
      r'sodium[\s:\-]+(\d+(?:\.\d+)?)\s*mg',
      r'sodio[\s:\-]+(\d+(?:\.\d+)?)\s*mg',
      r'sodyum[\s:\-]+(\d+(?:\.\d+)?)\s*mg',
      r'صوديوم[\s:\-]+(\d+(?:\.\d+)?)\s*mg',
    ]);

    final salt = parseMetric([
      r'salt[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'sel[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'sal[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'tuz[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'ملح[\s:\-]+(\d+(?:\.\d+)?)\s*g',
    ]) ?? (sodium != null ? (sodium / 1000.0) * 2.5 : null);

    final protein = parseMetric([
      r'protein[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'prote[ií]nas[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'بروتين[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'بروتين[\s:\-]+(\d+(?:\.\d+)?)',
    ]);

    final carbs = parseMetric([
      r'total carbohydrate[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'carbohydrate[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'carbs[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'karbonhidrat[\s:\-]+(\d+(?:\.\d+)?)\s*g',
      r'كربوهيدرات[\s:\-]+(\d+(?:\.\d+)?)\s*g',
    ]);

    final hasMacros = calories != null || sugar != null || fat != null || satFat != null || salt != null || protein != null;
    final nutrition = hasMacros
        ? NutritionPer100(
            kcal: calories,
            carbsG: carbs,
            sugarG: sugar,
            fatG: fat,
            satFatG: satFat,
            saltG: salt,
            proteinG: protein,
          )
        : null;

    final hasData = (extractedIngredients != null && extractedIngredients.isNotEmpty) || hasMacros;

    // 3. Determine if crucial details are present (not strict!)
    bool crucialDetails = false;
    if (raw.trim().length >= 15) {
      if (hasMacros) {
        crucialDetails = true;
      } else if (extractedIngredients != null && extractedIngredients.trim().length >= 20) {
        crucialDetails = true;
      } else {
        // Check for cosmetic INCI ingredients (e.g. lotions, creams)
        final cosmeticKeywords = [
          'aqua', 'water', 'glycerin', 'cetearyl', 'alcohol', 'dimethicone',
          'parfum', 'fragrance', 'acid', 'extract', 'oil', 'stearate',
          'glycol', 'phenoxyethanol', 'carbomer', 'sodium hydroxide',
          'butyrospermum', 'tocopherol', 'niacinamide', 'ceramide',
          'panthenol', 'paraben', 'sulfate', 'lotion', 'cream', 'shea'
        ];
        int cosmeticMatches = 0;
        for (final kw in cosmeticKeywords) {
          if (lower.contains(kw)) cosmeticMatches++;
        }
        if (cosmeticMatches >= 2) {
          crucialDetails = true;
        } else {
          // If 3+ commas are present in a paragraph > 40 chars, it's an ingredient list
          final commaCount = lower.split(',').length - 1;
          if (commaCount >= 3 && raw.length > 40) {
            crucialDetails = true;
          }
        }
      }
    }

    return LabelOcrResult(
      rawText: raw,
      ingredients: extractedIngredients,
      nutrition: nutrition,
      hasData: hasData,
      hasCrucialDetails: crucialDetails,
    );
  }
}
