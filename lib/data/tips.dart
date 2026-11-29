library;

import 'package:hive_flutter/hive_flutter.dart';

/// Represents a calm, 12-year-old readable educational health or cosmetic tip.
class HealthTip {
  final String id;
  final String category; // 'nutrition', 'ingredients', 'cosmetics', 'habits'
  final Map<String, String> text;

  const HealthTip({
    required this.id,
    required this.category,
    required this.text,
  });

  /// Returns the localized tip text, falling back to English.
  String localizedText(String langCode) {
    return text[langCode] ?? text['en'] ?? '';
  }
}

/// Collection of ~30 calm, informative educational tips with daily rotation
class TipsData {
  static const List<HealthTip> allTips = [
    HealthTip(
      id: 'tip_order',
      category: 'ingredients',
      text: {
        'en': 'Ingredients are listed from most to least. If sugar is near the top, the product is mostly sugar.',
        'ar': 'تُرتب المكونات حسب الكمية من الأكثر إلى الأقل. إذا كان السكر في المقدمة، فالمنتج يتكون معظمه من السكر.',
        'es': 'Los ingredientes se ordenan de mayor a menor cantidad. Si el azúcar está al inicio, es el ingrediente principal.',
        'tr': 'Malzemeler en çoktan en aza doğru sıralanır. İlk sırada şeker varsa, ürünün çoğu şekerdir.',
      },
    ),
    HealthTip(
      id: 'tip_sugar_names',
      category: 'ingredients',
      text: {
        'en': 'Sugar hides behind many names: dextrose, maltodextrin, high-fructose corn syrup, and cane syrup.',
        'ar': 'يختبئ السكر وراء أسماء عديدة: دكستروز، مالتودكسترين، شراب الذرة عالي الفركتوز، وشراب القصب.',
        'es': 'El azúcar se oculta bajo muchos nombres: dextrosa, maltodextrina, jarabe de maíz y jugo de caña.',
        'tr': 'Şeker birçok isim arkasına saklanır: dekstroz, maltodekstrin, mısır şurubu ve kamış suyu.',
      },
    ),
    HealthTip(
      id: 'tip_fiber',
      category: 'nutrition',
      text: {
        'en': 'Dietary fiber slows down digestion, helping prevent sudden blood sugar spikes and afternoon energy crashes.',
        'ar': 'تبطئ الألياف الغذائية عملية الهضم، مما يمنع الارتفاعات والانخفاضات المفاجئة في سكر الدم.',
        'es': 'La fibra dietética ralentiza la digestión y ayuda a evitar picos y caídas bruscas de glucosa.',
        'tr': 'Diyet lifi sindirimi yavaşlatır, kan şekerindeki ani dalgalanmaları önlemeye yardımcı olur.',
      },
    ),
    HealthTip(
      id: 'tip_sat_fat',
      category: 'nutrition',
      text: {
        'en': 'Limiting saturated fats from ultra-processed snacks helps maintain healthy heart and cholesterol levels.',
        'ar': 'التقليل من الدهون المشبعة في الأطعمة المصنعة يساعد في الحفاظ على صحة القلب والكوليسترول.',
        'es': 'Limitar las grasas saturadas de ultraprocesados ayuda a mantener un colesterol saludable.',
        'tr': 'Aşırı işlenmiş gıdalardaki doymuş yağı sınırlamak sağlıklı kolesterol seviyelerini korur.',
      },
    ),
    HealthTip(
      id: 'tip_salt',
      category: 'nutrition',
      text: {
        'en': 'Over 70% of dietary salt comes from packaged foods and bread, not from the salt shaker on your table.',
        'ar': 'أكثر من 70% من الصوديوم يأتي من الأطعمة المغلفة والخبز، وليس من مملحة طعامك.',
        'es': 'Más del 70% del sodio proviene de alimentos envasados y pan, no del salero de mesa.',
        'tr': 'Alınan sodyumun %70\'inden fazlası sofradaki tuzluktan değil, paketli gıdalar ve ekmekten gelir.',
      },
    ),
    HealthTip(
      id: 'tip_short_list',
      category: 'ingredients',
      text: {
        'en': 'A short, recognizable ingredient list usually signals a less industrially altered food.',
        'ar': 'قائمة المكونات القصيرة والواضحة تشير عادةً إلى طعام أقل تعرضًا للمعالجة الصناعية.',
        'es': 'Una lista corta y clara de ingredientes suele indicar un alimento menos procesado.',
        'tr': 'Kısa ve anlaşılır bir içerik listesi genellikle daha az endüstriyel işlem görmüş gıdaya işaret eder.',
      },
    ),
    HealthTip(
      id: 'tip_whole_food',
      category: 'habits',
      text: {
        'en': 'Whole foods like apples, eggs, and oats only have one ingredient: themselves!',
        'ar': 'الأطعمة الكاملة مثل التفاح والبيض والشوفان تحتوي على مكون واحد فقط: نفسها!',
        'es': 'Los alimentos integrales como manzanas, huevos o avena solo tienen un ingrediente: ¡ellos mismos!',
        'tr': 'Elma, yumurta veya yulaf gibi doğal gıdaların tek bir malzemesi vardır: kendileri!',
      },
    ),
    HealthTip(
      id: 'tip_seed_oils',
      category: 'ingredients',
      text: {
        'en': 'Repeatedly heating industrial seed oils in frying damages their fats and creates inflammatory compounds.',
        'ar': 'إعادة تسخين الزيوت النباتية المكررة في القلي يضر بدهونها وينتج مركبات مسببة للالتهاب.',
        'es': 'Recalentar aceites vegetales refinados daña sus grasas y genera compuestos inflamatorios.',
        'tr': 'Rafine bitkisel yağların tekrar tekrar ısıtılması yağ asitlerini bozar ve iltihaplanmaya yol açabilir.',
      },
    ),
    HealthTip(
      id: 'tip_emulsifiers',
      category: 'ingredients',
      text: {
        'en': 'Certain synthetic emulsifiers in processed foods can irritate the protective barrier of your gut.',
        'ar': 'بعض المستحلبات الصناعية في الأطعمة المعالجة قد تهيج الغشاء الواقي لأمعائك.',
        'es': 'Algunos emulsionantes sintéticos pueden irritar la capa protectora del intestino.',
        'tr': 'Bazı sentetik emülgatörler sindirim sisteminin koruyucu bariyerini tahriş edebilir.',
      },
    ),
    HealthTip(
      id: 'tip_protein_breakfast',
      category: 'nutrition',
      text: {
        'en': 'A protein-rich breakfast stabilizes morning blood glucose and stops mid-afternoon energy crashes.',
        'ar': 'وجبة الإفطار الغنية بالبروتين تثبت سكر الدم صباحًا وتمنع هبوط الطاقة بعد الظهر.',
        'es': 'Un desayuno rico en proteínas estabiliza la glucosa y evita los bajones de energía por la tarde.',
        'tr': 'Protein açısından zengin bir kahvaltı kan şekerini dengeler ve öğleden sonraki yorgunluğu önler.',
      },
    ),
    HealthTip(
      id: 'tip_sweeteners',
      category: 'ingredients',
      text: {
        'en': 'Zero-calorie artificial sweeteners can still maintain cravings for intensely sweet foods.',
        'ar': 'المحليات الصناعية الخالية من السعرات قد تبقي على رغبتك الشديدة في تناول المذاقات شديدة الحلاوة.',
        'es': 'Los edulcorantes artificiales sin calorías pueden mantener el deseo de sabores muy dulces.',
        'tr': 'Kalorisiz yapay tatlandırıcılar, beynin aşırı tatlı tatlara olan isteğini sürdürmesine neden olabilir.',
      },
    ),
    HealthTip(
      id: 'tip_dyes',
      category: 'ingredients',
      text: {
        'en': 'Artificial food dyes like Red 40 add no nutritional value and may trigger sensitivities in children.',
        'ar': 'الأصباغ الغذائية الصناعية مثل Red 40 لا تقدم أي قيمة غذائية وقد تسبب حساسية لدى بعض الأطفال.',
        'es': 'Los colorantes artificiales no aportan nutrición y pueden provocar sensibilidad en algunos niños.',
        'tr': 'Yapay gıda boyaları besin değeri taşımaz ve bazı çocuklarda hassasiyete yol açabilir.',
      },
    ),
    HealthTip(
      id: 'tip_hydration',
      category: 'habits',
      text: {
        'en': 'Drinking enough water supports smooth digestion and maintains your skin\'s natural moisture barrier.',
        'ar': 'شرب كميات كافية من الماء يدعم الهضم ويحافظ على حاجز الترطيب الطبيعي لبشرتك.',
        'es': 'Beber suficiente agua favorece la digestión y mantiene la barrera de hidratación de la piel.',
        'tr': 'Yeterli su içmek sindirimi destekler ve cildin doğal nem bariyerini korumaya yardımcı olur.',
      },
    ),
    HealthTip(
      id: 'tip_serving_size',
      category: 'nutrition',
      text: {
        'en': 'Always check the serving size: small snack bags frequently contain 2 or 3 portions.',
        'ar': 'تحقق دائمًا من حجم الحصة: فالعبوة الصغيرة غالبًا ما تُحسب كحصتين أو ثلاث حصص.',
        'es': 'Revisa siempre el tamaño de la porción: muchos paquetes pequeños contienen 2 o 3 porciones.',
        'tr': 'Her zaman porsiyon boyutuna bakın: küçük paketler bile 2-3 porsiyon sayılabilir.',
      },
    ),
    HealthTip(
      id: 'tip_nitrites',
      category: 'ingredients',
      text: {
        'en': 'Processed meats like bacon and sausages often contain sodium nitrite preservatives. Moderation is best.',
        'ar': 'اللحوم المصنعة غالبًا ما تحتوي على مادة نتريت الصوديوم الحافظة، ومن الأفضل تناولها باعتدال.',
        'es': 'Los embutidos procesados suelen contener nitrito de sodio, por lo que conviene moderarlos.',
        'tr': 'İşlenmiş şarküteri ürünleri sodyum nitrit koruyucuları içerir, ölçülü tüketmek en iyisidir.',
      },
    ),
    HealthTip(
      id: 'tip_satiety',
      category: 'habits',
      text: {
        'en': 'Your stomach takes roughly 20 minutes to signal fullness to your brain. Eating slowly prevents overeating.',
        'ar': 'تستغرق معدتك حوالي 20 دقيقة لإرسال إشارات الشبع إلى عقلك. الأكل ببطء يمنع الإفراط في الطعام.',
        'es': 'El estómago tarda unos 20 minutos en avisar al cerebro de que está lleno. Comer despacio ayuda.',
        'tr': 'Midenin beyne tokluk sinyali göndermesi yaklaşık 20 dakika sürer. Yavaş yemek porsiyon kontrolünü kolaylaştırır.',
      },
    ),
    HealthTip(
      id: 'tip_fragrance',
      category: 'cosmetics',
      text: {
        'en': 'Added synthetic fragrance or "parfum" is the most common cause of cosmetic-related skin irritation.',
        'ar': 'العطور الصناعية في مستحضرات التجميل هي السبب الرئيسي لحساسية وتهيج البشرة.',
        'es': 'El perfume o fragancia sintética es la principal causa de alergias e irritaciones en cosméticos.',
        'tr': 'Kozmetiklerdeki sentetik parfüm, cilt alerjisi ve tahrişinin en yaygın nedenidir.',
      },
    ),
    HealthTip(
      id: 'tip_comedogenic',
      category: 'cosmetics',
      text: {
        'en': 'Heavy oils like coconut oil on facial skin can easily clog pores for acne-prone individuals.',
        'ar': 'الزيوت الثقيلة مثل زيت جوز الهند قد تسد مسام الوجه لدى أصحاب البشرة المعرضة لحب الشباب.',
        'es': 'Aceites densos como el de coco pueden tapar los poros faciales en pieles con tendencia acneica.',
        'tr': 'Hindistan cevizi yağı gibi ağır yağlar yüz gözeneklerini tıkayarak sivilceye yol açabilir.',
      },
    ),
    HealthTip(
      id: 'tip_ceramides',
      category: 'cosmetics',
      text: {
        'en': 'Ceramides in skincare act like mortar between bricks, sealing in moisture and blocking irritants.',
        'ar': 'تعمل السيراميدات كالملاط بين خلايا البشرة، فتحبس الرطوبة وتمنع دخول المهيجات.',
        'es': 'Las ceramidas actúan como cemento entre células, reteniendo humedad y bloqueando irritantes.',
        'tr': 'Seramidler cilt hücreleri arasında harç görevi görerek nemi hapseder ve tahriş edicileri engeller.',
      },
    ),
    HealthTip(
      id: 'tip_niacinamide',
      category: 'cosmetics',
      text: {
        'en': 'Niacinamide (Vitamin B3) is a gentle active that calms redness, balances oil, and strengthens skin.',
        'ar': 'النياسيناميد (فيتامين B3) مكون لطيف يهدئ الاحمرار وينظم إفراز الدهون ويقوي البشرة.',
        'es': 'La niacinamida (vitamina B3) calma rojeces, equilibra la grasa y refuerza la barrera cutánea.',
        'tr': 'Niasinamid (B3 vitamini) kızarıklığı yatıştıran, sebumu dengeleyen ve cilt bariyerini güçlendiren nazik bir maddedir.',
      },
    ),
    HealthTip(
      id: 'tip_cleanser_ph',
      category: 'cosmetics',
      text: {
        'en': 'A gentle cleanser with a slightly acidic pH (5.0–5.5) protects your acid mantle from dryness.',
        'ar': 'الغسول ذو درجة الحموضة المتوازنة (5.0 إلى 5.5) يحمي الغلاف الحمضي الطبيعي لبشرتك من الجفاف.',
        'es': 'Un limpiador con pH ligeramente ácido (5.0 a 5.5) protege el manto ácido de la piel.',
        'tr': 'Hafif asidik pH\'a sahip bir temizleyici (5.0 - 5.5) cildin koruyucu tabakasını kuruluktan korur.',
      },
    ),
    HealthTip(
      id: 'tip_sunscreen',
      category: 'cosmetics',
      text: {
        'en': 'Daily sunscreen shields your skin from UVA rays that penetrate clouds and glass all year round.',
        'ar': 'واقي الشمس اليومي يحمي بشرتك من أشعة UVA غير المرئية التي تخترق الغيوم ونوافذ المنازل.',
        'es': 'El protector solar diario protege contra los rayos UVA que atraviesan nubes y ventanas todo el año.',
        'tr': 'Günlük güneş kremi, bulutlardan ve pencerelerden geçen UVA ışınlarına karşı yıl boyu korur.',
      },
    ),
    HealthTip(
      id: 'tip_wash_produce',
      category: 'habits',
      text: {
        'en': 'Washing fresh produce under cold running water removes surface dirt, bacteria, and agricultural residue.',
        'ar': 'غسل الفواكه والخضار تحت ماء الصنبور الجاري يزيل الأتربة والبكتيريا وبقايا المبيدات السطحية.',
        'es': 'Lavar frutas y verduras bajo el grifo elimina suciedad, bacterias y residuos agrícolas superficiales.',
        'tr': 'Meyve ve sebzeleri akan su altında yıkamak yüzeydeki kir, bakteri ve kalıntıları temizler.',
      },
    ),
    HealthTip(
      id: 'tip_canned_food',
      category: 'nutrition',
      text: {
        'en': 'Rinsing canned beans and vegetables with water can wash away up to 40% of added sodium.',
        'ar': 'غسل البقوليات والخضروات المعلبة بالماء يمكن أن يزيل ما يصل إلى 40% من الصوديوم المضاف.',
        'es': 'Enjuagar legumbres y verduras enlatadas con agua puede eliminar hasta un 40% del sodio añadido.',
        'tr': 'Konserve fasulye ve sebzeleri suyla durulamak eklenmiş sodyumun %40\'ına kadarını uzaklaştırabilir.',
      },
    ),
    HealthTip(
      id: 'tip_dark_chocolate',
      category: 'nutrition',
      text: {
        'en': 'Dark chocolate with 70%+ cocoa contains rich flavonoid antioxidants with significantly less sugar.',
        'ar': 'الشوكولاتة الداكنة بنسبة 70%+ كاكاو غنية بمضادات الأكسدة وتحتوي على سكر أقل بكثير.',
        'es': 'El chocolate negro con más del 70% de cacao aporta antioxidantes y mucho menos azúcar.',
        'tr': '%70 ve üzeri kakao içeren bitter çikolata bol miktarda antioksidan ve çok daha az şeker içerir.',
      },
    ),
    HealthTip(
      id: 'tip_trans_fats',
      category: 'ingredients',
      text: {
        'en': 'Avoid "partially hydrogenated oils" on labels. They contain industrial trans fats that harm heart health.',
        'ar': 'تجنب المنتجات التي تحتوي على "زيوت مهدرجة جزئيًا" لأنها دهون متحولة تضر بصحة القلب.',
        'es': 'Evita los "aceites parcialmente hidrogenados": son grasas trans que elevan el riesgo cardíaco.',
        'tr': '"Kısmen hidrojene yağlar" içeren ürünlerden uzak durun; bunlar kalp sağlığına zararlı trans yağlardır.',
      },
    ),
    HealthTip(
      id: 'tip_alcohol_denat',
      category: 'cosmetics',
      text: {
        'en': 'Denatured alcohol at the top of cosmetic formulas can strip natural oils, leading to rebound dryness.',
        'ar': 'الكحول المحوّل في بداية قائمة المكونات التجميلية قد يجفف البشرة ويضعف حاجز الترطيب.',
        'es': 'El alcohol desnaturalizado en los primeros lugares puede resecar y debilitar la piel.',
        'tr': 'İçerik listesinin başında yer alan denatüre alkol cildi kurutabilir ve nem bariyerini zayıflatabilir.',
      },
    ),
    HealthTip(
      id: 'tip_preservatives_skin',
      category: 'cosmetics',
      text: {
        'en': 'Preservatives in water-based lotions are essential to prevent dangerous bacterial and mold contamination.',
        'ar': 'المواد الحافظة في المستحضرات المائية ضرورية لمنع نمو العفن والفطريات والبكتيريا الضارة.',
        'es': 'Los conservantes en cosméticos a base de agua son esenciales para evitar hongos y bacterias.',
        'tr': 'Su bazlı kozmetiklerdeki koruyucular küf ve bakteri oluşumunu önlemek için gereklidir.',
      },
    ),
    HealthTip(
      id: 'tip_frozen_veggies',
      category: 'habits',
      text: {
        'en': 'Plain frozen vegetables are flash-frozen at peak ripeness, preserving just as many nutrients as fresh ones.',
        'ar': 'الخضروات المجمدة بدون إضافات تُجمد بسرعة بعد الحصاد وتحتفظ بنفس الفيتامينات كالطازجة.',
        'es': 'Las verduras congeladas naturales se ultracongelan al cosecharse y conservan todos sus nutrientes.',
        'tr': 'Katkısız dondurulmuş sebzeler hasattan hemen sonra şoklandığı için taze sebzeler kadar vitaminlidir.',
      },
    ),
    HealthTip(
      id: 'tip_fruit_sugar',
      category: 'nutrition',
      text: {
        'en': 'Whole fruit contains natural sugar bound to water and fiber, making it far healthier than fruit juice.',
        'ar': 'الفركتوز في الفاكهة الكاملة مرتبط طبيعيًا بالماء والألياف، مما يجعله أكثر صحة بكثير من العصير.',
        'es': 'La fructosa en fruta entera viene con fibra y agua, siendo mucho más saludable que los zumos.',
        'tr': 'Meyvedeki doğal şeker su ve lifle birlikte bulunur, bu yüzden meyve sularından çok daha sağlıklıdır.',
      },
    ),
  ];

  /// Returns the daily rotated tip based on the day of the year.
  static HealthTip getDailyTip([DateTime? date]) {
    final now = date ?? DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
    final index = dayOfYear.abs() % allTips.length;
    return allTips[index];
  }

  /// Checks if the user dismissed the tip card today.
  static bool isDismissedToday([DateTime? date]) {
    try {
      final now = date ?? DateTime.now();
      final key = 'dismissed_tip_${now.year}_${now.month}_${now.day}';
      if (!Hive.isBoxOpen('settings')) return false;
      return Hive.box('settings').get(key, defaultValue: false) == true;
    } catch (_) {
      return false;
    }
  }

  /// Records that the user dismissed the tip card today.
  static Future<void> dismissToday([DateTime? date]) async {
    try {
      final now = date ?? DateTime.now();
      final key = 'dismissed_tip_${now.year}_${now.month}_${now.day}';
      if (Hive.isBoxOpen('settings')) {
        await Hive.box('settings').put(key, true);
      }
    } catch (_) {}
  }
}
