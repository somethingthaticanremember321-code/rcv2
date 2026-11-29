import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../models/scan_item.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui/product_tile.dart';
import 'product_sheet.dart';
import '../services/legacy_verdict_adapter.dart';
import '../providers/theme_provider.dart';
import '../providers/user_provider.dart';
import '../services/translation_service.dart';

enum HistoryFilter { all, food, beauty, bad, poor, good, excellent }

class HistoryScreen extends ConsumerStatefulWidget {
  final VoidCallback? onNavigateScan;

  const HistoryScreen({
    super.key,
    this.onNavigateScan,
  });

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  HistoryFilter _selectedFilter = HistoryFilter.all;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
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

  List<ScanItem> _applyFilter(List<ScanItem> items) {
    if (_selectedFilter == HistoryFilter.all) return items;

    return items.where((item) {
      final s100 = item.score100 > 0
          ? item.score100
          : (item.healthScore * 10).round().clamp(0, 100);

      switch (_selectedFilter) {
        case HistoryFilter.food:
          return !item.isCosmetic;
        case HistoryFilter.beauty:
          return item.isCosmetic;
        case HistoryFilter.bad:
          return s100 < 25;
        case HistoryFilter.poor:
          return s100 >= 25 && s100 < 50;
        case HistoryFilter.good:
          return s100 >= 50 && s100 < 75;
        case HistoryFilter.excellent:
          return s100 >= 75;
        case HistoryFilter.all:
          return true;
      }
    }).toList();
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

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(storageProvider);
    final favorites = history.where((e) => e.isFavorite).toList();
    final accent = ref.watch(accentThemeProvider).color;
    final lang = ref.watch(languageProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final textPrimary = AppTheme.getTextPrimary(context);
    final textSecondary = AppTheme.getTextSecondary(context);
    final surfaceColor = AppTheme.getSurfaceColor(context);
    final dividerColor = AppTheme.getDividerColor(context);

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      appBar: AppBar(
        title: Text(
          TranslationService.tr(lang, 'scan_history'),
          style: GoogleFonts.outfit(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
        backgroundColor: AppTheme.getBackgroundColor(context),
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          if (history.isNotEmpty)
            IconButton(
              icon: Icon(
                PhosphorIcons.trash(PhosphorIconsStyle.bold),
                color: AppTheme.scoreBad,
                size: 20,
              ),
              onPressed: () => _clearAllHistory(lang),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            height: 40,
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: dividerColor),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(10),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              labelColor: Colors.white,
              unselectedLabelColor: textSecondary,
              labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 13),
              unselectedLabelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w500, fontSize: 13),
              tabs: [
                Tab(text: '${TranslationService.tr(lang, 'all_tab')} (${history.length})'),
                Tab(text: '${TranslationService.tr(lang, 'favorites_tab')} (${favorites.length})'),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Filter Chips Row
          _buildFilterChipsRow(lang, accent, isDark, textPrimary, textSecondary, surfaceColor, dividerColor),
          // Tab views
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildList(_applyFilter(history), lang, accent, textPrimary, textSecondary, surfaceColor, dividerColor),
                _buildList(_applyFilter(favorites), lang, accent, textPrimary, textSecondary, surfaceColor, dividerColor),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChipsRow(
    String lang,
    Color accent,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
    Color surfaceColor,
    Color dividerColor,
  ) {
    final filters = [
      HistoryFilter.all,
      HistoryFilter.food,
      HistoryFilter.beauty,
      HistoryFilter.bad,
      HistoryFilter.poor,
      HistoryFilter.good,
      HistoryFilter.excellent,
    ];

    String filterLabel(HistoryFilter filter) {
      switch (filter) {
        case HistoryFilter.all:
          return TranslationService.tr(lang, 'filter_all');
        case HistoryFilter.food:
          return TranslationService.tr(lang, 'filter_food');
        case HistoryFilter.beauty:
          return TranslationService.tr(lang, 'filter_beauty');
        case HistoryFilter.bad:
          return TranslationService.tr(lang, 'filter_bad');
        case HistoryFilter.poor:
          return TranslationService.tr(lang, 'filter_poor');
        case HistoryFilter.good:
          return TranslationService.tr(lang, 'filter_good');
        case HistoryFilter.excellent:
          return TranslationService.tr(lang, 'filter_excellent');
      }
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: filters.map((f) {
          final isSelected = _selectedFilter == f;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(filterLabel(f)),
              selected: isSelected,
              onSelected: (_) => setState(() => _selectedFilter = f),
              selectedColor: accent,
              backgroundColor: surfaceColor,
              labelStyle: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? Colors.white : textSecondary,
              ),
              side: BorderSide(
                color: isSelected ? accent : dividerColor,
              ),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              showCheckmark: false,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildList(
    List<ScanItem> items,
    String lang,
    Color accent,
    Color textPrimary,
    Color textSecondary,
    Color surfaceColor,
    Color dividerColor,
  ) {
    if (items.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: surfaceColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: dividerColor),
                ),
                child: Icon(
                  PhosphorIcons.barcode(PhosphorIconsStyle.bold),
                  size: 32,
                  color: accent,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                TranslationService.tr(lang, 'no_scans_yet'),
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                TranslationService.tr(lang, 'no_scans_subtitle'),
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  color: textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 100),
      itemCount: items.length,
      separatorBuilder: (_, __) => Divider(height: 1, color: dividerColor),
      itemBuilder: (context, index) {
        final item = items[index];
        final globalIndex = ref.read(storageProvider).indexOf(item);
        final s100 = item.score100 > 0
            ? item.score100
            : (item.healthScore * 10).round().clamp(0, 100);

        return Dismissible(
          key: Key('${item.timestamp.toIso8601String()}_$index'),
          direction: DismissDirection.endToStart,
          background: Container(
            color: AppTheme.scoreBad,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            child: Icon(PhosphorIcons.trash(PhosphorIconsStyle.bold), color: Colors.white, size: 22),
          ),
          onDismissed: (_) {
            if (globalIndex != -1) {
              ref.read(storageProvider.notifier).removeScan(globalIndex);
            }
          },
          child: ProductTile(
            productName: item.productName,
            brand: item.brand,
            imageUrl: item.imageUrl,
            score: s100,
            isCosmetic: item.isCosmetic,
            subtitle: DateFormat('MMM d, yyyy').format(item.timestamp),
            onTap: () => _openProductSheet(item),
          ),
        );
      },
    );
  }
}
