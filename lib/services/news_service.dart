import 'package:flutter/foundation.dart';
import 'ai_gateway.dart';

class NewsService {
  // NewsAPI key lives exclusively server-side inside Supabase Edge Function `ai-proxy` (`kind: news_feed`).

  /// Fetches live health-focused news articles via Supabase `ai-proxy`.
  /// Uses server-side source whitelisting + local health keyword filter + AI fallback.
  static Future<List<Map<String, dynamic>>> fetchArticles({String? query, int page = 1}) async {
    try {
      final articlesRaw = await AiGateway.fetchNews(query: query, page: page);
      if (articlesRaw.isNotEmpty) {
        final List<Map<String, dynamic>> parsedArticles = [];
        for (final raw in articlesRaw) {
          if (raw['title'] == null ||
              raw['title'] == '[Removed]' ||
              raw['url'] == null ||
              raw['urlToImage'] == null) {
            continue;
          }

          final title = raw['title'].toString();
          final description = raw['description']?.toString() ?? '';

          if (_isLikelyHealthContent(title, description)) {
            parsedArticles.add({
              'title': title,
              'description': description,
              'content': raw['content']?.toString() ?? '',
              'imageUrl': raw['urlToImage'].toString(),
              'url': raw['url'].toString(),
              'source': (raw['source'] is Map ? raw['source']['name'] : raw['source'])?.toString() ?? 'Health News',
              'publishedAt': raw['publishedAt']?.toString() ?? '',
            });
          }
        }

        if (parsedArticles.length >= 5) {
          return parsedArticles.take(15).toList();
        }

        if (parsedArticles.isNotEmpty) {
          final aiFiltered = await _aiFilterArticles(parsedArticles);
          return aiFiltered.isNotEmpty ? aiFiltered : (page == 1 ? _getFallbackArticles() : []);
        }
      }
      return page == 1 ? _getFallbackArticles() : [];
    } catch (e) {
      debugPrint('NewsService Exception: $e');
      return page == 1 ? _getFallbackArticles() : [];
    }
  }

  /// Quick local check — is this article likely about health/nutrition/skincare?
  static bool _isLikelyHealthContent(String title, String description) {
    final combined = '$title $description'.toLowerCase();

    // Must contain at least one health keyword
    const healthKeywords = [
      'health', 'nutrition', 'food', 'diet', 'ingredient', 'sugar',
      'protein', 'vitamin', 'mineral', 'organic', 'processed', 'additive',
      'skincare', 'cosmetic', 'skin', 'dermatolog', 'calorie', 'fat',
      'sodium', 'fiber', 'antioxidant', 'supplement', 'wellness',
      'eating', 'meal', 'recipe', 'nutrient', 'obesity', 'diabetes',
      'cholesterol', 'heart', 'gut', 'microbiome', 'probiotic',
      'preservative', 'artificial', 'clean label', 'whole food',
      'plant-based', 'vegan', 'gluten', 'allergy', 'intolerance',
    ];

    // Must NOT contain political/irrelevant keywords
    const blockedKeywords = [
      'trump', 'biden', 'election', 'congress', 'senate', 'republican',
      'democrat', 'political', 'military', 'war', 'invasion', 'sanctions',
      'stock market', 'cryptocurrency', 'bitcoin', 'nfl', 'nba',
      'celebrity', 'hollywood', 'entertainment', 'murder', 'shooting',
    ];

    final hasHealth = healthKeywords.any((kw) => combined.contains(kw));
    final hasBlocked = blockedKeywords.any((kw) => combined.contains(kw));

    return hasHealth && !hasBlocked;
  }

  /// AI post-filter: asks DeepSeek to verify each article is health-focused.
  /// Used as a safety net when the keyword check is uncertain.
  static Future<List<Map<String, dynamic>>> _aiFilterArticles(
      List<Map<String, dynamic>> articles) async {
    if (articles.isEmpty) return articles;

    try {
      // Build a batch prompt for efficiency
      final titlesText = articles
          .asMap()
          .entries
          .map((e) => '${e.key + 1}. "${e.value['title']}" — ${e.value['description']}')
          .join('\n');

      final content = await AiGateway.complete(
        kind: 'news',
        messages: [
          {
            'role': 'system',
            'content':
                'You filter news articles for a health/food scanner app. For each article below, respond with ONLY the numbers of articles that are specifically about food, nutrition, health, dietary science, skincare, or cosmetic safety. Exclude anything political, entertainment, sports, or unrelated. Respond with just comma-separated numbers, e.g. "1,3,5". If none qualify, respond "NONE".'
          },
          {'role': 'user', 'content': titlesText}
        ],
      );

      if (content.trim().toUpperCase() == 'NONE') return [];

      // Parse the indices
      final indices = content
          .split(',')
          .map((s) => int.tryParse(s.trim()))
          .where((n) => n != null && n >= 1 && n <= articles.length)
          .map((n) => n! - 1)
          .toList();

      return indices.map((i) => articles[i]).toList();
    } catch (e) {
      debugPrint('NewsService AI filter error: $e');
    }

    // If AI filter fails, return what we have (already keyword-filtered)
    return articles;
  }

  /// Expanded fallback library — 10 evergreen health/nutrition articles
  /// that are always true and relevant regardless of age.
  static List<Map<String, dynamic>> _getFallbackArticles() {
    return [
      {
        'title': 'The Hidden Dangers of Ultra-Processed Foods',
        'description':
            'Ultra-processed foods make up nearly 60% of calories consumed in many countries. Studies link UPFs to obesity, heart disease, and cancer. Here\'s what to look for on labels.',
        'imageUrl':
            'https://images.unsplash.com/photo-1550547660-d9450f859349?q=80&w=600&auto=format&fit=crop',
        'url': 'https://www.who.int/news-room/fact-sheets/detail/healthy-diet',
        'source': 'WHO',
        'publishedAt': DateTime.now().toIso8601String(),
      },
      {
        'title': 'Is Your Skincare Routine Toxic?',
        'description':
            'Many popular cosmetics contain endocrine disruptors like parabens and phthalates. Learn which ingredients to watch out for on every label.',
        'imageUrl':
            'https://images.unsplash.com/photo-1615397323862-520e588da623?q=80&w=600&auto=format&fit=crop',
        'url': 'https://www.ewg.org/skindeep/',
        'source': 'EWG',
        'publishedAt':
            DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
      },
      {
        'title': 'Sugar: The Sweet Poison You Can\'t Stop Eating',
        'description':
            'The WHO recommends no more than 25g of added sugar per day. Most people consume 3x that amount. Sugar has over 60 hidden names on ingredient labels.',
        'imageUrl':
            'https://images.unsplash.com/photo-1558618666-fcd25c85f82e?q=80&w=600&auto=format&fit=crop',
        'url': 'https://www.health.harvard.edu/heart-health/the-sweet-danger-of-sugar',
        'source': 'Harvard Health',
        'publishedAt':
            DateTime.now().subtract(const Duration(days: 3)).toIso8601String(),
      },
      {
        'title': 'Why NOVA Classification Matters for Your Health',
        'description':
            'The NOVA food classification system ranks foods from 1 (unprocessed) to 4 (ultra-processed). Multiple studies show NOVA 4 foods increase mortality risk by up to 62%.',
        'imageUrl':
            'https://images.unsplash.com/photo-1498837167922-ddd27525d352?q=80&w=600&auto=format&fit=crop',
        'url': 'https://www.fao.org/3/ca5644en/ca5644en.pdf',
        'source': 'FAO / UN',
        'publishedAt':
            DateTime.now().subtract(const Duration(days: 5)).toIso8601String(),
      },
      {
        'title': 'Seed Oils: The Controversial Ingredient in Everything',
        'description':
            'Soybean oil, canola oil, and corn oil are in 90% of processed foods. The debate over their inflammatory effects is backed by emerging research on omega-6 ratios.',
        'imageUrl':
            'https://images.unsplash.com/photo-1474979266404-7eaacbcd87c5?q=80&w=600&auto=format&fit=crop',
        'url': 'https://www.healthline.com/nutrition/are-vegetable-and-seed-oils-bad',
        'source': 'Healthline',
        'publishedAt':
            DateTime.now().subtract(const Duration(days: 7)).toIso8601String(),
      },
      {
        'title': 'Red 40, Yellow 5: Food Dyes Banned in Europe but Legal in the US',
        'description':
            'Several artificial food colorings linked to hyperactivity in children are still widely used in American products. The EU requires warning labels; the US does not.',
        'imageUrl':
            'https://images.unsplash.com/photo-1621939514649-280e2ee25f60?q=80&w=600&auto=format&fit=crop',
        'url': 'https://www.consumerreports.org/health/food-safety/food-dyes-linked-to-health-problems-in-children-a1128642014/',
        'source': 'Consumer Reports',
        'publishedAt':
            DateTime.now().subtract(const Duration(days: 10)).toIso8601String(),
      },
      {
        'title': 'The Gut Microbiome: Why Processed Food Destroys It',
        'description':
            'Your gut contains trillions of bacteria that control immunity, mood, and weight. Ultra-processed foods reduce microbial diversity by up to 30% in just 10 days.',
        'imageUrl':
            'https://images.unsplash.com/photo-1505576399279-0d754c0ce407?q=80&w=600&auto=format&fit=crop',
        'url': 'https://www.health.harvard.edu/staying-healthy/can-gut-bacteria-improve-your-health',
        'source': 'Harvard Health',
        'publishedAt':
            DateTime.now().subtract(const Duration(days: 14)).toIso8601String(),
      },
      {
        'title': 'Reading Nutrition Labels Like a Pro',
        'description':
            'Most people only check calories. But the ingredient list order, serving size tricks, and "natural flavors" loophole are where companies hide the truth.',
        'imageUrl':
            'https://images.unsplash.com/photo-1604719312566-8912e9227c6a?q=80&w=600&auto=format&fit=crop',
        'url': 'https://www.fda.gov/food/new-nutrition-facts-label/how-understand-and-use-nutrition-facts-label',
        'source': 'FDA',
        'publishedAt':
            DateTime.now().subtract(const Duration(days: 20)).toIso8601String(),
      },
      {
        'title': 'Sodium: The Silent Killer in Everyday Foods',
        'description':
            'The AHA recommends no more than 2,300mg of sodium per day. A single fast food meal can contain 3,000mg+. Excess sodium is the #1 dietary risk factor for death globally.',
        'imageUrl':
            'https://images.unsplash.com/photo-1518110925495-5fe2fda0442c?q=80&w=600&auto=format&fit=crop',
        'url': 'https://www.heart.org/en/healthy-living/healthy-eating/eat-smart/sodium',
        'source': 'American Heart Association',
        'publishedAt':
            DateTime.now().subtract(const Duration(days: 25)).toIso8601String(),
      },
      {
        'title': 'Clean Eating on a Budget: What Science Actually Says',
        'description':
            'Eating clean doesn\'t have to be expensive. Studies show that buying seasonal produce, frozen vegetables, and bulk whole grains costs less than processed alternatives per nutrient.',
        'imageUrl':
            'https://images.unsplash.com/photo-1490818387583-1baba5e638af?q=80&w=600&auto=format&fit=crop',
        'url': 'https://www.eatright.org/food/planning/smart-shopping/eating-right-on-a-budget',
        'source': 'Academy of Nutrition',
        'publishedAt':
            DateTime.now().subtract(const Duration(days: 30)).toIso8601String(),
      },
    ];
  }
}
