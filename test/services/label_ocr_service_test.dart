import 'package:flutter_test/flutter_test.dart';
import 'package:yuck/services/label_ocr_service.dart';

void main() {
  group('LabelOcrService Multilingual & Crucial Details Tests', () {
    test('Normalizes Eastern Arabic numerals and separators correctly', () {
      const raw = 'السعرات: ٢٥٠ سعرة، الدهون: ١٢٫٥g، السكر: ٨g';
      final normalized = LabelOcrService.normalizeNumerals(raw);
      expect(normalized, contains('250'));
      expect(normalized, contains('12.5g'));
      expect(normalized, contains('8g'));
    });

    test('Parses English nutrition table and detects crucial details', () {
      const ocr = '''
Nutrition Facts
Per 100g
Calories 450 kcal
Total Fat 18.5g
Saturated Fat 4.2g
Total Sugars 22g
Sodium 320mg
Protein 6.5g
Ingredients: Whole grain oats, sugar, canola oil, rice flour, honey, salt.
''';

      final res = LabelOcrService.parseLabelText(ocr);
      expect(res.hasData, isTrue);
      expect(res.hasCrucialDetails, isTrue);
      expect(res.nutrition, isNotNull);
      expect(res.nutrition?.kcal, equals(450));
      expect(res.nutrition?.fatG, equals(18.5));
      expect(res.nutrition?.satFatG, equals(4.2));
      expect(res.nutrition?.sugarG, equals(22.0));
      expect(res.nutrition?.proteinG, equals(6.5));
      expect(res.ingredients, contains('Whole grain oats'));
    });

    test('Parses Arabic nutrition table and Eastern numerals', () {
      const arabicOcr = '''
حقائق غذائية
حجم الحصة: 100g
السعرات: ٢٨٠ kcal
الدهون: ٩٫٢g
دهون مشبعة: ٢٫١g
السكريات: ١٤g
البروتين: ٥٫٠g
الملح: ٠٫٨g
المكونات: حليب مجفف، سكر، زيت نباتي، كاكاو، ملح طعام، نكهة الفانيليا.
''';

      final res = LabelOcrService.parseLabelText(arabicOcr);
      expect(res.hasData, isTrue);
      expect(res.hasCrucialDetails, isTrue);
      expect(res.nutrition?.kcal, equals(280));
      expect(res.nutrition?.fatG, equals(9.2));
      expect(res.nutrition?.satFatG, equals(2.1));
      expect(res.nutrition?.sugarG, equals(14.0));
      expect(res.nutrition?.proteinG, equals(5.0));
      expect(res.nutrition?.saltG, equals(0.8));
      expect(res.ingredients, contains('حليب مجفف'));
    });

    test('Parses Spanish nutrition table accurately', () {
      const spanishOcr = '''
Información Nutricional por 100g
Energía: 390 kcal
Grasas: 14g
Grasas Saturadas: 3.5g
Azúcares: 19g
Sal: 1.2g
Proteínas: 7g
Ingredientes: Harina de trigo, aceite de girasol, azúcar, sal marina.
''';

      final res = LabelOcrService.parseLabelText(spanishOcr);
      expect(res.hasCrucialDetails, isTrue);
      expect(res.nutrition?.kcal, equals(390));
      expect(res.nutrition?.fatG, equals(14.0));
      expect(res.nutrition?.satFatG, equals(3.5));
      expect(res.nutrition?.sugarG, equals(19.0));
      expect(res.nutrition?.saltG, equals(1.2));
    });

    test('Parses Turkish nutrition table accurately', () {
      const turkishOcr = '''
Besin Değerleri (100g için)
Enerji: 420 kcal
Yağ: 16g
Doymuş Yağ: 5g
Şeker: 24g
Tuz: 0.9g
Protein: 8g
İçindekiler: Buğday unu, bitkisel yağ, şeker, kakao tozu, tuz.
''';

      final res = LabelOcrService.parseLabelText(turkishOcr);
      expect(res.hasCrucialDetails, isTrue);
      expect(res.nutrition?.kcal, equals(420));
      expect(res.nutrition?.fatG, equals(16.0));
      expect(res.nutrition?.satFatG, equals(5.0));
      expect(res.nutrition?.sugarG, equals(24.0));
      expect(res.nutrition?.saltG, equals(0.9));
    });

    test('Detects lotion & skincare INCI ingredients as crucial details', () {
      const lotionOcr = '''
CeraVe Daily Moisturizing Lotion
Ingredients: Aqua / Water / Eau, Glycerin, Caprylic/Capric Triglyceride, Niacinamide, Cetearyl Alcohol, Dimethicone, Phenoxyethanol, Ceramide NP, Ceramide AP, Sodium Lauroyl Lactylate, Hyaluronic Acid, Xanthan Gum.
''';

      final res = LabelOcrService.parseLabelText(lotionOcr, isCosmetic: true);
      expect(res.hasCrucialDetails, isTrue);
      expect(res.ingredients, contains('Aqua'));
    });

    test('Identifies weird, blank, or front-marketing text as missing crucial details', () {
      // 1. Completely blank or tiny text
      final blankRes = LabelOcrService.parseLabelText('   ');
      expect(blankRes.hasCrucialDetails, isFalse);

      final tinyRes = LabelOcrService.parseLabelText('200 ml');
      expect(tinyRes.hasCrucialDetails, isFalse);

      // 2. Front of packaging (brand logo, marketing tagline only, no nutrition/ingredients)
      const frontLogoOcr = '''
NIVEA MEN
DEEP
BLACK CHARCOAL
48H ANTI-PERSPIRANT
150 ml
''';
      final frontRes = LabelOcrService.parseLabelText(frontLogoOcr, isCosmetic: true);
      expect(frontRes.hasCrucialDetails, isFalse);

      // 3. Blurry garbage symbols
      const garbageOcr = '||| / / \\ --- ????? ####';
      final garbageRes = LabelOcrService.parseLabelText(garbageOcr);
      expect(garbageRes.hasCrucialDetails, isFalse);
    });
  });
}
