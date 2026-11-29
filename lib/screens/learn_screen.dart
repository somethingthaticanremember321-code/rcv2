import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import '../providers/theme_provider.dart';
import '../providers/user_provider.dart';
import '../services/news_service.dart';
import '../services/translation_service.dart';
import 'package:google_fonts/google_fonts.dart';

class LiveNewsNotifier extends StateNotifier<AsyncValue<List<Map<String, dynamic>>>> {
  LiveNewsNotifier() : super(const AsyncValue.loading()) {
    _fetchInitial();
  }

  int _page = 1;
  bool _hasMore = true;
  bool _isLoadingMore = false;

  Future<void> _fetchInitial() async {
    state = const AsyncValue.loading();
    try {
      final news = await NewsService.fetchArticles(page: 1);
      _page = 1;
      _hasMore = news.isNotEmpty;
      state = AsyncValue.data(news);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> fetchMore() async {
    if (state is AsyncLoading || !_hasMore || _isLoadingMore) return;
    
    _isLoadingMore = true;
    final currentList = state.value ?? [];
    
    try {
      final moreNews = await NewsService.fetchArticles(page: _page + 1);
      if (moreNews.isEmpty) {
        _hasMore = false;
      } else {
        _page++;
        state = AsyncValue.data([...currentList, ...moreNews]);
      }
    } catch (e) {
      debugPrint('Error fetching more news: $e');
    } finally {
      _isLoadingMore = false;
    }
  }
}

final liveNewsProvider = StateNotifierProvider<LiveNewsNotifier, AsyncValue<List<Map<String, dynamic>>>>((ref) {
  return LiveNewsNotifier();
});

/// Provider that loads articles from Firestore, with hardcoded fallback.
final learnArticlesProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  try {
    final data = await Supabase.instance.client
        .from('learn_articles')
        .select()
        .order('order', ascending: true);

    if (data.isNotEmpty) {
      return data.map((item) {
        return {
          'title': item['title'] ?? '',
          'subtitle': item['subtitle'] ?? '',
          'icon': item['icon'] ?? 'school',
          'color': item['color'] ?? '0xFF2196F3',
          'section': item['section'] ?? 'general',
          'bullets': List<String>.from(item['bullets'] ?? []),
        };
      }).toList();
    }
  } catch (e) {
    debugPrint('Failed to load remote articles from Supabase: $e');
  }

  // Fallback to hardcoded articles
  return _defaultArticles;
});

/// Provider for additives (loaded from Firestore with fallback).
final learnAdditivesProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  try {
    final data = await Supabase.instance.client
        .from('learn_additives')
        .select()
        .order('order', ascending: true);

    if (data.isNotEmpty) {
      return data.map((item) {
        return {
          'name': item['name'] ?? '',
          'description': item['description'] ?? '',
        };
      }).toList();
    }
  } catch (e) {
    debugPrint('Failed to load remote additives from Supabase: $e');
  }

  return _defaultAdditives;
});

const List<Map<String, dynamic>> _defaultArticles = [
  {
    'title': 'How Scores Work (0 to 100)',
    'subtitle': 'A clear, scientific score with no guesswork.',
    'icon': 'calculate',
    'color': '0xFF2196F3',
    'section': 'nutrition',
    'bullets': [
      'Nutrition (60 points): Based on sugar, saturated fat, calories, salt, fiber, and protein per 100g.',
      'Additives (30 points): Clean ingredients earn full points. Risky additives lower the score.',
      'Organic & Processing (10 points): Organic certified and minimally processed foods get a bonus.',
      'Cosmetics: Rated based on ingredient safety, with hormone disruptors and allergens flagged.',
    ],
  },
  {
    'title': 'Understanding Processing (NOVA)',
    'subtitle': 'The global standard for food processing levels.',
    'icon': 'science',
    'color': '0xFF9C27B0',
    'section': 'nutrition',
    'bullets': [
      'NOVA 1: Whole foods like fruit, raw nuts, fresh vegetables, and oats.',
      'NOVA 2: Basic culinary ingredients like olive oil, butter, and salt.',
      'NOVA 3: Simple processed foods like canned chickpeas and sourdough bread.',
      'NOVA 4: Ultra-processed foods with industrial additives and artificial flavorings. Keep these as rare treats.',
    ],
  },
  {
    'title': 'The Hidden Danger of Sugar',
    'subtitle': 'Sugar sneaks into everything. Here is why you should care.',
    'icon': 'cookie',
    'color': '0xFFFF9800',
    'section': 'nutrition',
    'bullets': [
      'Foods with more than 20g of sugar per 100g get flagged red on your scan.',
      'High sugar causes energy crashes and puts stress on your metabolism.',
      'Look out for hidden sugars under names like dextrose, maltodextrin, and corn syrup.',
      'Choose whole fruit when you crave sweetness — fiber slows down sugar absorption.',
    ],
  },
  {
    'title': 'Industrial Seed Oils',
    'subtitle': 'Why choosing the right cooking oils matters for your body.',
    'icon': 'local_fire',
    'color': '0xFFE91E63',
    'section': 'nutrition',
    'bullets': [
      'Cheap oils like soybean, canola, and corn oil are refined at high temperatures.',
      'They easily oxidize and trigger inflammatory responses in the digestive tract.',
      'Extra virgin olive oil, avocado oil, and coconut oil are far more stable and nutritious.',
      'Yuck flags hidden seed oils in dressings, chips, and baked snacks.',
    ],
  },
];

const List<Map<String, dynamic>> _defaultAdditives = [
  {
    'name': 'Red 40 / Allura Red',
    'description': 'Artificial color linked to hyperactivity in children.',
  },
  {
    'name': 'Aspartame',
    'description': 'Artificial sweetener with potential carcinogenic risks.',
  },
  {
    'name': 'BHA & BHT',
    'description':
        'Preservatives classified as possible human carcinogens.',
  },
  {
    'name': 'Sodium Nitrite',
    'description':
        'Curing agent in processed meats that forms cancer-causing nitrosamines.',
  },
];

IconData _resolveIcon(String iconName) {
  switch (iconName) {
    case 'calculate':
      return Icons.calculate_rounded;
    case 'science':
      return Icons.science_rounded;
    case 'cookie':
      return Icons.cookie_rounded;
    case 'fitness':
      return Icons.fitness_center_rounded;
    case 'water':
      return Icons.water_drop_rounded;
    case 'heart':
      return Icons.favorite_rounded;
    case 'shield':
      return Icons.shield_rounded;
    case 'local_fire':
      return Icons.local_fire_department_rounded;
    default:
      return Icons.school_rounded;
  }
}

class LearnScreen extends ConsumerWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color ?? (Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black);
    final subTextColor = Theme.of(context).textTheme.bodyMedium?.color ?? (Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.black87);
    final accent = ref.watch(accentThemeProvider).color;
    final lang = ref.watch(languageProvider);

    final articlesAsync = ref.watch(learnArticlesProvider);
    final additivesAsync = ref.watch(learnAdditivesProvider);
    final newsAsync = ref.watch(liveNewsProvider);

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      appBar: AppBar(
        title: Text(
          TranslationService.tr(lang, 'learn_title'),
          style: AppTheme.editorialDisplayStyle(context, fontSize: 23, color: textColor),
        ),
        backgroundColor: AppTheme.getBackgroundColor(context),
        centerTitle: false,
        actions: [
          // Pull to refresh
          IconButton(
            icon: Icon(Icons.refresh_rounded,
                color: subTextColor.withValues(alpha: 0.5), size: 20),
            onPressed: () {
              ref.invalidate(learnArticlesProvider);
              ref.invalidate(learnAdditivesProvider);
              ref.invalidate(liveNewsProvider);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(learnArticlesProvider);
          ref.invalidate(learnAdditivesProvider);
          ref.invalidate(liveNewsProvider);
        },
        color: accent,
        child: NotificationListener<ScrollNotification>(
          onNotification: (ScrollNotification scrollInfo) {
            if (scrollInfo.metrics.pixels >= scrollInfo.metrics.maxScrollExtent - 200) {
              ref.read(liveNewsProvider.notifier).fetchMore();
            }
            return false;
          },
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            children: [
          _buildHeroCard(context, accent, isDark),
          const SizedBox(height: 32),
          
          Text(TranslationService.tr(lang, 'learn_live_news'),
              style: GoogleFonts.outfit(
                  color: textColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5)),
          const SizedBox(height: 16),
          
          newsAsync.when(
            data: (news) => _buildNewsFeed(context, news, accent, textColor, subTextColor, isDark),
            loading: () => Center(child: CircularProgressIndicator(color: accent)),
            error: (e, _) => Text(TranslationService.tr(lang, 'learn_failed_news'), style: GoogleFonts.outfit(color: subTextColor)),
          ),

          const SizedBox(height: 32),
          Text(TranslationService.tr(lang, 'learn_guides'),
              style: GoogleFonts.outfit(
                  color: textColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5)),
          const SizedBox(height: 16),

          // Articles from Firestore (or fallback)
          articlesAsync.when(
            data: (articles) => Column(
              children: articles
                  .map((article) => Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _buildArticleCard(
                          context,
                          article['title'] as String,
                          article['subtitle'] as String,
                          _resolveIcon(article['icon'] as String),
                          Color(int.parse(article['color'] as String)),
                          List<String>.from(article['bullets'] as List),
                          textColor,
                          subTextColor,
                          isDark,
                        ),
                      ))
                  .toList(),
            ),
            loading: () => Padding(
              padding: const EdgeInsets.all(32),
              child: Center(
                  child: CircularProgressIndicator(
                      color: accent, strokeWidth: 2)),
            ),
            error: (e, _) => Text(TranslationService.tr(lang, 'learn_failed_articles'),
                style: GoogleFonts.outfit(color: subTextColor)),
          ),

          const SizedBox(height: 16),
          Text(TranslationService.tr(lang, 'learn_additives_title'),
              style: GoogleFonts.outfit(
                  color: textColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5)),
          const SizedBox(height: 16),

          // Additives from Firestore (or fallback)
          additivesAsync.when(
            data: (additives) => Column(
              children: additives
                  .map((additive) => _buildAdditiveRow(
                        additive['name'] as String,
                        additive['description'] as String,
                        AppTheme.coralAction,
                        isDark,
                        textColor,
                        subTextColor,
                      ))
                  .toList(),
            ),
            loading: () => const SizedBox(),
            error: (e, _) => const SizedBox(),
          ),

          const SizedBox(height: 48),
        ],
      ),
      ),
      ),
    );
  }

  Widget _buildNewsFeed(BuildContext context, List<Map<String, dynamic>> articles, Color accent, Color textColor, Color subTextColor, bool isDark) {
    if (articles.isEmpty) return const SizedBox();
    
    return Column(
      children: articles.map((article) {
        return GestureDetector(
          onTap: () => _showNewsDetailSheet(context, article, accent, textColor, subTextColor, isDark),
          child: Container(
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.cardDark : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.05)),
              boxShadow: [
                if (!isDark)
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 4))
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (article['imageUrl'] != null && article['imageUrl'].toString().isNotEmpty)
                  Image.network(
                    article['imageUrl'] as String,
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 160,
                      color: isDark ? Colors.white10 : Colors.black12,
                      child: const Center(child: Icon(Icons.broken_image)),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.newspaper_rounded, size: 14, color: accent),
                          const SizedBox(width: 4),
                          Text(
                            article['source'] as String,
                            style: TextStyle(color: accent, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        article['title'] as String,
                        style: TextStyle(
                            color: textColor,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            height: 1.3),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        article['description'] as String,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: subTextColor, fontSize: 13, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  void _showNewsDetailSheet(BuildContext context, Map<String, dynamic> article, Color accent, Color textColor, Color subTextColor, bool isDark) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppTheme.cardDark : AppTheme.lightSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.8,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) {
            return Column(
              children: [
                // Drag handle
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 12, bottom: 8),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : Colors.black12,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.all(24),
                    children: [
                      // Source chip
                      Row(
                        children: [
                          Icon(Icons.newspaper_rounded, size: 14, color: accent),
                          const SizedBox(width: 6),
                          Text(
                            article['source'].toString().toUpperCase(),
                            style: TextStyle(
                              color: accent,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Title
                      Text(
                        article['title'] as String,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 20),
                      // Main Image
                      if (article['imageUrl'] != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.network(
                            article['imageUrl'] as String,
                            width: double.infinity,
                            height: 220,
                            fit: BoxFit.cover,
                          ),
                        ),
                      const SizedBox(height: 24),
                      // Description
                      Text(
                        article['description'] as String,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 16,
                          height: 1.6,
                        ),
                      ),
                      if (article['content'] != null && article['content'].toString().isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(
                          article['content'].toString().replaceAll(RegExp(r'\[\+\d+ chars\]'), '').trim(),
                          style: TextStyle(
                            color: subTextColor,
                            fontSize: 15,
                            height: 1.6,
                          ),
                        ),
                      ],
                      const SizedBox(height: 32),
                      // Action Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: isDark ? Colors.black : Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 18),
                          ),
                          onPressed: () async {
                            final url = Uri.parse(article['url'] as String);
                            if (await canLaunchUrl(url)) {
                              await launchUrl(url, mode: LaunchMode.externalApplication);
                            }
                          },
                          child: const Text(
                            'Read Full Article',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: Text(
                          'Opened in external browser',
                          style: TextStyle(color: subTextColor, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildHeroCard(BuildContext context, Color accent, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Knowledge is Power',
                  style: GoogleFonts.outfit(
                    color: isDark ? Colors.white : const Color(0xFF18181B),
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Explore the science behind our scanning engine and learn how to eat cleaner.',
                  style: GoogleFonts.outfit(
                    color: (isDark ? Colors.white : const Color(0xFF18181B))
                        .withValues(alpha: 0.7),
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.school_rounded, color: accent, size: 32),
          ),
        ],
      ),
    );
  }

  Widget _buildArticleCard(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
    Color color,
    List<String> bulletPoints,
    Color textColor,
    Color subTextColor,
    bool isDark,
  ) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        collapsedBackgroundColor:
            isDark ? AppTheme.cardDark : AppTheme.lightSurface,
        backgroundColor: isDark ? AppTheme.cardDark : AppTheme.lightSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : const Color(0xFFE5E5EA)),
        ),
        collapsedShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : const Color(0xFFE5E5EA)),
        ),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        title: Text(title,
            style: GoogleFonts.outfit(
                color: textColor, fontWeight: FontWeight.bold, fontSize: 15)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Text(subtitle,
              style: GoogleFonts.outfit(
                  color: subTextColor, fontSize: 13, height: 1.3)),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: bulletPoints.map((point) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 6),
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                            color: color, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(point,
                            style: GoogleFonts.outfit(
                                color: textColor.withValues(alpha: 0.8),
                                fontSize: 14,
                                height: 1.4)),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdditiveRow(String name, String desc, Color dotColor,
      bool isDark, Color textColor, Color subTextColor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardDark : AppTheme.lightSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.05)
                : const Color(0xFFE5E5EA)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 4),
            width: 10,
            height: 10,
            decoration:
                BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: GoogleFonts.outfit(
                        color: textColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 15)),
                const SizedBox(height: 4),
                Text(desc,
                    style: GoogleFonts.outfit(
                        color: subTextColor, fontSize: 13, height: 1.4)),
              ],
            ),
          )
        ],
      ),
    );
  }
}
