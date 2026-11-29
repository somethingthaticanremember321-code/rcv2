import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../data/verified_swaps_database.dart';
import '../models/product_facts.dart';
import '../models/product_verdict.dart';
import '../models/scan_item.dart';
import '../providers/theme_provider.dart';
import '../providers/user_provider.dart';
import '../services/legacy_verdict_adapter.dart';
import '../services/ai_gateway.dart';
import '../services/ai_service.dart';
import '../services/rate_limiter.dart';
import '../services/storage_service.dart';
import '../services/translation_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui/product_tile.dart';
import '../widgets/ui/score_badge.dart';
import 'product_sheet.dart';
import 'paywall_screen.dart';

enum HistoryFilter { all, food, beauty, favorites }

class SwapPair {
  final ScanItem original;
  final Alternative alternative;

  const SwapPair({
    required this.original,
    required this.alternative,
  });
}

/// Unified, high-contrast Activity Screen combining Scanned History and Clean Swaps.
class ActivityScreen extends ConsumerStatefulWidget {
  final VoidCallback? onNavigateScan;

  const ActivityScreen({
    super.key,
    this.onNavigateScan,
  });

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  HistoryFilter _selectedFilter = HistoryFilter.all;
  String _searchQuery = '';
  String _selectedSwapCategory = 'all';

  final TextEditingController _swapSearchController = TextEditingController();
  final ClientRateLimiter _swapLimiter = ClientRateLimiter(
    cooldown: const Duration(seconds: 5),
    maxPerWindow: 6,
    window: const Duration(minutes: 1),
  );
  final Map<String, List<VerifiedSwapItem>> _swapCache = {};
  bool _isSearchingWebSwaps = false;
  String _lastWebQuery = '';
  List<VerifiedSwapItem> _webSearchResults = [];

  Future<void> _performWebSwapSearch(String query, String lang) async {
    if (_isSearchingWebSwaps) return;
    final clean = query.trim();
    if (clean.isEmpty) return;

    FocusScope.of(context).unfocus();
    final userPlan = ref.read(userPlanProvider);
    final isPro = userPlan == UserPlan.pro || userPlan == UserPlan.yearly;
    if (!isPro) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const PaywallScreen()));
      return;
    }

    final cacheKey = '${lang}_${clean.toLowerCase()}';
    final cached = _swapCache[cacheKey];
    if (cached != null) {
      setState(() {
        _lastWebQuery = clean;
        _webSearchResults = cached;
      });
      return;
    }

    if (!_swapLimiter.tryAcquire()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(TranslationService.tr(lang, 'rate_limit_cooldown')),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _isSearchingWebSwaps = true;
      _lastWebQuery = clean;
    });

    try {
      final results = await AIService.findWebSwaps(
        clean,
        language: lang,
        isPro: isPro,
      );

      if (results.isNotEmpty) {
        _swapCache[cacheKey] = results;
      }

      if (mounted) {
        setState(() {
          _webSearchResults = results;
          _isSearchingWebSwaps = false;
        });
      }
    } on AiLimitReachedException catch (e) {
      if (mounted) {
        setState(() => _isSearchingWebSwaps = false);
        final msg = e.isBurst
            ? TranslationService.tr(lang, 'rate_limit_burst')
                .replaceAll('{sec}', '${e.retryAfterSeconds ?? 30}')
            : TranslationService.tr(lang, 'rate_limit_daily');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppTheme.coralAction,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error searching web swaps: $e');
      if (mounted) {
        setState(() {
          _isSearchingWebSwaps = false;
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _swapSearchController.dispose();
    super.dispose();
  }

  void _clearAllHistory(String lang) {
    showDialog(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF27272A) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            TranslationService.tr(lang, 'delete_history_title'),
            style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
          ),
          content: Text(
            TranslationService.tr(lang, 'delete_history_body'),
            style: GoogleFonts.outfit(color: isDark ? Colors.white70 : Colors.black54),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                TranslationService.tr(lang, 'cancel'),
                style: GoogleFonts.outfit(color: isDark ? Colors.white54 : Colors.black54),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.scoreBad,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                elevation: 0,
              ),
              onPressed: () {
                ref.read(storageProvider.notifier).clearAll();
                Navigator.pop(context);
              },
              child: Text(
                TranslationService.tr(lang, 'delete_all'),
                style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    );
  }

  List<ScanItem> _filterHistory(List<ScanItem> items) {
    var filtered = items;

    // 1. Text Search
    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.trim().toLowerCase();
      filtered = filtered
          .where((item) =>
              item.productName.toLowerCase().contains(q) ||
              item.brand.toLowerCase().contains(q))
          .toList();
    }

    // 2. Category Filter
    switch (_selectedFilter) {
      case HistoryFilter.food:
        return filtered.where((item) => !item.isCosmetic).toList();
      case HistoryFilter.beauty:
        return filtered.where((item) => item.isCosmetic).toList();
      case HistoryFilter.favorites:
        return filtered.where((item) => item.isFavorite).toList();
      case HistoryFilter.all:
        return filtered;
    }
  }

  List<SwapPair> _extractSwaps(List<ScanItem> history) {
    final List<SwapPair> swaps = [];
    final Set<String> seenAltNames = {};

    for (final item in history) {
      final s100 = item.score100 > 0
          ? item.score100
          : (item.healthScore * 10).round().clamp(0, 100);

      // Only poor/moderate products trigger smart swaps
      if (s100 >= 75) continue;

      final verdict = LegacyVerdictAdapter.fromV1(item.aiResult, legacyScore100: s100);

      if (verdict.alternatives.isNotEmpty) {
        for (final alt in verdict.alternatives) {
          final key = alt.name.trim().toLowerCase();
          if (key.isNotEmpty && !seenAltNames.contains(key) && alt.score > s100) {
            seenAltNames.add(key);
            swaps.add(SwapPair(original: item, alternative: alt));
          }
        }
      } else {
        // Fallback to verified catalog swaps for this product
        final dbSwaps = VerifiedSwapsDatabase.findSwapsFor(item.productName);
        for (final s in dbSwaps) {
          final key = s.name.trim().toLowerCase();
          if (key.isNotEmpty && !seenAltNames.contains(key) && s.score > s100) {
            seenAltNames.add(key);
            swaps.add(SwapPair(original: item, alternative: s.toAlternative()));
          }
        }
      }
    }

    swaps.sort((a, b) => b.alternative.score.compareTo(a.alternative.score));
    return swaps;
  }

  void _openProductSheet(ScanItem item) {
    final s100 = item.score100 > 0
        ? item.score100
        : (item.healthScore * 10).round().clamp(0, 100);

    ProductSheet.show(
      context: context,
      facts: LegacyVerdictAdapter.factsFromV1(
        name: item.productName,
        brand: item.brand,
        barcode: item.barcode,
        imageUrl: item.imageUrl,
        json: item.aiResult,
      ),
      verdict: LegacyVerdictAdapter.fromV1(
        item.aiResult,
        legacyScore100: s100,
      ),
      isFavorite: item.isFavorite,
      onToggleFavorite: (fav) {
        final idx = ref.read(storageProvider).indexOf(item);
        if (idx != -1) {
          ref.read(storageProvider.notifier).toggleFavorite(idx);
        }
      },
    );
  }

  void _openSwapSheet(SwapPair pair, String lang) {
    final userPlan = ref.read(userPlanProvider);
    final isPro = userPlan == UserPlan.pro || userPlan == UserPlan.yearly;
    if (!isPro) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const PaywallScreen()));
      return;
    }
    final isCosmetic = pair.original.isCosmetic;
    final facts = ProductFacts(
      name: pair.alternative.name,
      brand: pair.alternative.brand,
      barcode: '',
      imageUrl: pair.alternative.imageUrl,
      category: isCosmetic ? ProductCategory.cosmetic : ProductCategory.food,
    );

    final overviewText = (pair.alternative.reason != null && pair.alternative.reason!.isNotEmpty)
        ? pair.alternative.reason!
        : 'A cleaner, healthier alternative to ${pair.original.productName}.';

    final verdict = ProductVerdict(
      score: pair.alternative.score,
      verdict: pair.alternative.verdict,
      overview: overviewText,
      isCosmetic: isCosmetic,
      alternatives: const [],
    );

    ProductSheet.show(
      context: context,
      facts: facts,
      verdict: verdict,
    );
  }

  void _openCatalogSwapSheet(VerifiedSwapItem item) {
    final userPlan = ref.read(userPlanProvider);
    final isPro = userPlan == UserPlan.pro || userPlan == UserPlan.yearly;
    if (!isPro) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const PaywallScreen()));
      return;
    }
    final facts = ProductFacts(
      name: item.name,
      brand: item.brand,
      barcode: '',
      category: ProductCategory.food,
    );

    final verdict = ProductVerdict(
      score: item.score,
      verdict: Verdict.excellent,
      overview: item.reason,
      keyTakeaways: item.cleanHighlights,
      alternatives: const [],
    );

    ProductSheet.show(
      context: context,
      facts: facts,
      verdict: verdict,
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final history = ref.watch(storageProvider);
    final hasPro = ref.watch(userPlanProvider) != UserPlan.free;
    final accent = ref.watch(accentThemeProvider).color;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final textPrimary = AppTheme.getTextPrimary(context);
    final textSecondary = AppTheme.getTextSecondary(context);
    final surfaceColor = AppTheme.getSurfaceColor(context);
    final dividerColor = AppTheme.getDividerColor(context);

    final userSwaps = _extractSwaps(history);

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      appBar: AppBar(
        title: Text(
          TranslationService.tr(lang, 'activity_title'),
          style: AppTheme.editorialDisplayStyle(
            context,
            fontSize: 23,
            color: textPrimary,
          ),
        ),
        backgroundColor: AppTheme.getBackgroundColor(context),
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          if (history.isNotEmpty)
            IconButton(
              icon: Icon(PhosphorIconsBold.trash, color: textSecondary, size: 20),
              tooltip: TranslationService.tr(lang, 'delete_all'),
              onPressed: () => _clearAllHistory(lang),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF27272A) : const Color(0xFFF4F4F5),
                borderRadius: BorderRadius.circular(22),
              ),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(20),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                labelColor: Colors.black,
                unselectedLabelColor: textSecondary,
                labelStyle: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w700),
                unselectedLabelStyle: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600),
                dividerColor: Colors.transparent,
                tabs: [
                  Tab(text: '${TranslationService.tr(lang, 'tab_history')} (${history.length})'),
                  Tab(text: '${TranslationService.tr(lang, 'tab_swaps')} (${userSwaps.length})'),
                ],
              ),
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // ── TAB 1: SCANNED HISTORY ──
          _buildHistoryTab(
            history,
            lang,
            accent,
            isDark,
            textPrimary,
            textSecondary,
            surfaceColor,
            dividerColor,
          ),

          // ── TAB 2: CLEAN SWAPS ──
          _buildSwapsTab(
            userSwaps,
            hasPro,
            lang,
            accent,
            isDark,
            textPrimary,
            textSecondary,
            surfaceColor,
            dividerColor,
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════════════
  // ── HISTORY TAB
  // ════════════════════════════════════════════════════════════════════════════
  Widget _buildHistoryTab(
    List<ScanItem> history,
    String lang,
    Color accent,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
    Color surfaceColor,
    Color dividerColor,
  ) {
    if (history.isEmpty) {
      return _buildHistoryEmptyState(lang, accent, textPrimary, textSecondary);
    }

    final filtered = _filterHistory(history);

    return Column(
      children: [
        // Search bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Container(
            height: 42,
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: dividerColor, width: 1),
            ),
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val),
              style: GoogleFonts.outfit(fontSize: 13, color: textPrimary),
              decoration: InputDecoration(
                hintText: TranslationService.tr(lang, 'search_hint') != 'search_hint'
                    ? TranslationService.tr(lang, 'search_hint')
                    : 'Search your scanned products...',
                hintStyle: GoogleFonts.outfit(fontSize: 13, color: textSecondary),
                prefixIcon: Icon(PhosphorIconsBold.magnifyingGlass, size: 16, color: textSecondary),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(PhosphorIconsBold.x, size: 14),
                        onPressed: () => setState(() => _searchQuery = ''),
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
        ),

        // Filter chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              _buildFilterChip(HistoryFilter.all, TranslationService.tr(lang, 'all_tab'), accent, textPrimary, textSecondary, surfaceColor),
              const SizedBox(width: 8),
              _buildFilterChip(HistoryFilter.food, TranslationService.tr(lang, 'food_tab'), accent, textPrimary, textSecondary, surfaceColor),
              const SizedBox(width: 8),
              _buildFilterChip(HistoryFilter.beauty, TranslationService.tr(lang, 'cosmetics_tab'), accent, textPrimary, textSecondary, surfaceColor),
              const SizedBox(width: 8),
              _buildFilterChip(HistoryFilter.favorites, TranslationService.tr(lang, 'favorites_tab'), accent, textPrimary, textSecondary, surfaceColor),
            ],
          ),
        ),
        const SizedBox(height: 6),

        // Scanned product list
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    'No matching products found',
                    style: GoogleFonts.outfit(color: textSecondary, fontSize: 14),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    final s100 = item.score100 > 0
                        ? item.score100
                        : (item.healthScore * 10).round().clamp(0, 100);

                    return Dismissible(
                      key: Key('history_${item.barcode}_${item.timestamp.millisecondsSinceEpoch}_$index'),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.scoreBad,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        child: const Icon(PhosphorIconsBold.trash, color: Colors.white, size: 22),
                      ),
                      onDismissed: (_) {
                        final globalIdx = history.indexOf(item);
                        if (globalIdx != -1) {
                          ref.read(storageProvider.notifier).removeScan(globalIdx);
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: ProductTile(
                                productName: item.productName,
                                brand: item.brand,
                                score: s100,
                                isCosmetic: item.isCosmetic,
                                imageUrl: item.imageUrl.isNotEmpty ? item.imageUrl : null,
                                onTap: () => _openProductSheet(item),
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                item.isFavorite ? PhosphorIconsFill.heart : PhosphorIconsBold.heart,
                                color: item.isFavorite ? AppTheme.scoreBad : textSecondary.withValues(alpha: 0.4),
                                size: 18,
                              ),
                              onPressed: () {
                                final globalIdx = history.indexOf(item);
                                if (globalIdx != -1) {
                                  ref.read(storageProvider.notifier).toggleFavorite(globalIdx);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(
    HistoryFilter filter,
    String label,
    Color accent,
    Color textPrimary,
    Color textSecondary,
    Color surfaceColor,
  ) {
    final isSelected = _selectedFilter == filter;
    final divider = AppTheme.getDividerColor(context);
    return Material(
      color: isSelected ? accent : surfaceColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () => setState(() => _selectedFilter = filter),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected ? accent : divider,
              width: 1,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.outfit(
              fontSize: 12.5,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
              color: isSelected ? AppTheme.contrastTextOn(accent) : textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHistoryEmptyState(
    String lang,
    Color accent,
    Color textPrimary,
    Color textSecondary,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(PhosphorIconsBold.barcode, size: 36, color: accent),
            ),
            const SizedBox(height: 20),
            Text(
              TranslationService.tr(lang, 'empty_history'),
              style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w700, color: textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              TranslationService.tr(lang, 'empty_history_sub'),
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(fontSize: 13, color: textSecondary, height: 1.4),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: widget.onNavigateScan,
              icon: const Icon(PhosphorIconsBold.scan, size: 18, color: Colors.black),
              label: Text(
                TranslationService.tr(lang, 'scan_product'),
                style: GoogleFonts.outfit(fontWeight: FontWeight.w700, color: Colors.black),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: accent,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════════════
  // ── CLEAN SWAPS TAB
  // ════════════════════════════════════════════════════════════════════════════
  Widget _buildSwapsTab(
    List<SwapPair> userSwaps,
    bool hasPro,
    String lang,
    Color accent,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
    Color surfaceColor,
    Color dividerColor,
  ) {
    final catalogSwaps = _selectedSwapCategory == 'all'
        ? VerifiedSwapsDatabase.allSwaps
        : VerifiedSwapsDatabase.allSwaps
            .where((s) => s.categoryKey == _selectedSwapCategory)
            .toList();

    return CustomScrollView(
      slivers: [
        // ── Search Any Product for Live Web Swaps ──
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _isSearchingWebSwaps ? accent : dividerColor,
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 14),
                      Icon(PhosphorIconsBold.sparkle, color: accent, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _swapSearchController,
                          textInputAction: TextInputAction.search,
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            color: textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                          onSubmitted: (val) => _performWebSwapSearch(val, lang),
                          decoration: InputDecoration(
                            hintText: TranslationService.tr(lang, 'search_swap_hint'),
                            hintStyle: GoogleFonts.outfit(
                              fontSize: 12,
                              color: textSecondary.withValues(alpha: 0.6),
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                      if (_swapSearchController.text.isNotEmpty)
                        IconButton(
                          icon: Icon(PhosphorIconsBold.x, size: 16, color: textSecondary),
                          onPressed: () {
                            _swapSearchController.clear();
                            setState(() {
                              _webSearchResults = [];
                              _lastWebQuery = '';
                            });
                          },
                        ),
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ElevatedButton(
                          onPressed: () => _performWebSwapSearch(_swapSearchController.text, lang),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: Colors.black,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            TranslationService.tr(lang, 'search_web_btn'),
                            style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),
                // Quick suggested cravings
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Text(
                        TranslationService.tr(lang, 'try_searching'),
                        style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.w600, color: textSecondary),
                      ),
                      const SizedBox(width: 8),
                      ...['Nutella', 'Cheetos', 'Oreos', 'Doritos', 'Red Bull', 'Mayonnaise'].map((tag) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ActionChip(
                            label: Text(tag, style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.w600)),
                            backgroundColor: isDark ? const Color(0xFF27272A) : const Color(0xFFF4F4F5),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            side: BorderSide.none,
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                            onPressed: () {
                              _swapSearchController.text = tag;
                              _performWebSwapSearch(tag, lang);
                            },
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Live Web Search Loading State
        if (_isSearchingWebSwaps) ...[
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: accent.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: accent),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          TranslationService.tr(lang, 'searching_web_swaps'),
                          style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w700, color: textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Grounding with DeepSeek Search & nutritional data...',
                          style: GoogleFonts.outfit(fontSize: 11, color: textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],

        // Live Web Search Results
        if (_webSearchResults.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(PhosphorIconsBold.globe, size: 14, color: accent),
                        const SizedBox(width: 4),
                        Text(
                          'LIVE AI SEARCH: "$_lastWebQuery"',
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: accent,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final item = _webSearchResults[index];
                  return _buildCatalogSwapCard(
                    item,
                    lang,
                    accent,
                    isDark,
                    textPrimary,
                    textSecondary,
                    surfaceColor,
                    dividerColor,
                  );
                },
                childCount: _webSearchResults.length,
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 16)),
        ],

        // Section 1: User's Discovered Swaps (if any)
        if (userSwaps.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Icon(PhosphorIconsBold.arrowsLeftRight, size: 18, color: accent),
                  const SizedBox(width: 8),
                  Text(
                    TranslationService.tr(lang, 'swaps_for_you'),
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final pair = userSwaps[index];
                  return _buildUserSwapCard(
                    pair,
                    lang,
                    accent,
                    isDark,
                    textPrimary,
                    textSecondary,
                    surfaceColor,
                    dividerColor,
                  );
                },
                childCount: userSwaps.length,
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 20)),
        ],

        // Section 2: Verified Clean Swaps Catalog Header
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(PhosphorIconsBold.sealCheck, size: 18, color: AppTheme.scoreExcellent),
                    const SizedBox(width: 8),
                    Text(
                      TranslationService.tr(lang, 'swaps_catalog'),
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  TranslationService.tr(lang, 'swaps_catalog_sub'),
                  style: GoogleFonts.outfit(fontSize: 12.5, color: textSecondary),
                ),
                if (!hasPro) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.scoreExcellent.withValues(alpha: isDark ? 0.14 : 0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppTheme.scoreExcellent.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppTheme.scoreExcellent.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            PhosphorIconsBold.sparkle,
                            color: isDark ? AppTheme.mintFresh : AppTheme.scoreExcellentTextLight,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                TranslationService.tr(lang, 'swaps_pro_banner_title'),
                                style: GoogleFonts.outfit(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                TranslationService.tr(lang, 'swaps_pro_banner_sub'),
                                style: GoogleFonts.outfit(
                                  fontSize: 11.5,
                                  color: textSecondary,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 40),
                            backgroundColor: AppTheme.scoreExcellentTextLight,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const PaywallScreen()),
                          ),
                          child: Text(
                            TranslationService.tr(lang, 'swaps_pro_banner_cta'),
                            style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),

                // Category chips for verified catalog (crisp Phosphor icons, zero emoji clutter)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildSwapCategoryChip('all', TranslationService.tr(lang, 'swaps_cat_all'), PhosphorIconsBold.squaresFour, accent, textPrimary, textSecondary, surfaceColor),
                      const SizedBox(width: 8),
                      _buildSwapCategoryChip('soda', TranslationService.tr(lang, 'swaps_cat_soda'), PhosphorIconsBold.brandy, accent, textPrimary, textSecondary, surfaceColor),
                      const SizedBox(width: 8),
                      _buildSwapCategoryChip('nut_butter', TranslationService.tr(lang, 'swaps_cat_nut_butter'), PhosphorIconsBold.acorn, accent, textPrimary, textSecondary, surfaceColor),
                      const SizedBox(width: 8),
                      _buildSwapCategoryChip('chocolate', TranslationService.tr(lang, 'swaps_cat_chocolate'), PhosphorIconsBold.cookie, accent, textPrimary, textSecondary, surfaceColor),
                      const SizedBox(width: 8),
                      _buildSwapCategoryChip('chips', TranslationService.tr(lang, 'swaps_cat_chips'), PhosphorIconsBold.bagSimple, accent, textPrimary, textSecondary, surfaceColor),
                      const SizedBox(width: 8),
                      _buildSwapCategoryChip('oil', TranslationService.tr(lang, 'swaps_cat_oil'), PhosphorIconsBold.drop, accent, textPrimary, textSecondary, surfaceColor),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Section 2 Cards: Verified Clean Swaps
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final item = catalogSwaps[index];
                return _buildCatalogSwapCard(
                  item,
                  lang,
                  accent,
                  isDark,
                  textPrimary,
                  textSecondary,
                  surfaceColor,
                  dividerColor,
                );
              },
              childCount: catalogSwaps.length,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSwapCategoryChip(
    String key,
    String label,
    IconData icon,
    Color accent,
    Color textPrimary,
    Color textSecondary,
    Color surfaceColor,
  ) {
    final isSelected = _selectedSwapCategory == key;
    final divider = AppTheme.getDividerColor(context);
    final selectedFg = AppTheme.contrastTextOn(accent);
    return Material(
      color: isSelected ? accent : surfaceColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () => setState(() => _selectedSwapCategory = key),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: isSelected ? accent : divider, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: isSelected ? selectedFg : textSecondary),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 12.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected ? selectedFg : textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserSwapCard(
    SwapPair pair,
    String lang,
    Color accent,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
    Color surfaceColor,
    Color dividerColor,
  ) {
    final origScore = pair.original.score100 > 0
        ? pair.original.score100
        : (pair.original.healthScore * 10).round().clamp(0, 100);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: dividerColor, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Original Product Row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.scoreBad.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  TranslationService.tr(lang, 'swaps_original'),
                  style: GoogleFonts.outfit(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.scoreBad,
                  ),
                ),
              ),
              const Spacer(),
              ScoreBadge(score: origScore, size: ScoreBadgeSize.small),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            pair.original.productName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.outfit(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: textPrimary,
              decoration: TextDecoration.lineThrough,
            ),
          ),
          const SizedBox(height: 10),

          // Divider with Swap Arrow
          Row(
            children: [
              Expanded(child: Divider(color: dividerColor)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Icon(PhosphorIconsBold.arrowDown, size: 14, color: AppTheme.scoreExcellent),
              ),
              Expanded(child: Divider(color: dividerColor)),
            ],
          ),
          const SizedBox(height: 8),

          // Clean Alternative Row (Tappable)
          InkWell(
            onTap: () => _openSwapSheet(pair, lang),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.scoreExcellent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.scoreExcellent.withValues(alpha: 0.25), width: 1),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.scoreExcellent.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                TranslationService.tr(lang, 'swaps_better_alt'),
                                style: GoogleFonts.outfit(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.scoreExcellent,
                                ),
                              ),
                            ),
                            if (pair.alternative.brand.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Text(
                                pair.alternative.brand,
                                style: GoogleFonts.outfit(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          pair.alternative.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                        if (pair.alternative.reason != null && pair.alternative.reason!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            pair.alternative.reason!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              color: textSecondary,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  ScoreBadge(score: pair.alternative.score, size: ScoreBadgeSize.small),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: InkWell(
              onTap: () {
                _swapSearchController.text = pair.original.productName;
                _performWebSwapSearch(pair.original.productName, lang);
              },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(PhosphorIconsBold.sparkle, size: 12, color: accent),
                    const SizedBox(width: 4),
                    Text(
                      TranslationService.tr(lang, 'search_web_btn'),
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCatalogSwapCard(
    VerifiedSwapItem item,
    String lang,
    Color accent,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
    Color surfaceColor,
    Color dividerColor,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: dividerColor, width: 1),
      ),
      child: InkWell(
        onTap: () => _openCatalogSwapSheet(item),
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (item.categoryKey == 'web_search')
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(PhosphorIconsBold.globe, size: 10, color: accent),
                                  const SizedBox(width: 4),
                                  Text(
                                    'AI WEB SEARCH',
                                    style: GoogleFonts.outfit(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      color: accent,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        Text(
                          item.brand.toUpperCase(),
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: accent,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.name,
                          style: GoogleFonts.outfit(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  ScoreBadge(score: item.score, size: ScoreBadgeSize.small),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                item.reason,
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  color: textSecondary,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 10),

              // Highlights
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: item.cleanHighlights.map((hl) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.scoreExcellent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppTheme.scoreExcellent.withValues(alpha: 0.25),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(PhosphorIconsBold.check, size: 10, color: AppTheme.scoreExcellent),
                        const SizedBox(width: 4),
                        Text(
                          hl,
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.scoreExcellent,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
