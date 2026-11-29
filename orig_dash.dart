import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../providers/theme_provider.dart';
import '../providers/user_provider.dart';
import '../services/storage_service.dart';
import '../services/gamification_service.dart';
import '../theme/app_theme.dart';
import 'scan_results_screen.dart';
import 'paywall_screen.dart';
import '../providers/shopping_list_provider.dart';
import '../services/offline_db_service.dart';
import '../services/usage_service.dart';
import '../services/goals_service.dart';


final recommendationsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final profile = ref.watch(healthProfileProvider);
  return OfflineDBService.getProfileRecommendations(profile);
});

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allHistory = ref.watch(storageProvider);
    final userPlan = ref.watch(userPlanProvider);
    final hasPro = userPlan != UserPlan.free;
    final isLegacyFree = Hive.box('settings').get('isLegacyFree', defaultValue: false) as bool;
    
    // Feature Lock: History Cap
    final history = (!hasPro && !isLegacyFree) ? allHistory.take(5).toList() : allHistory;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color ?? (isDark ? Colors.white : Colors.black);
    final subTextColor = Theme.of(context).textTheme.bodyMedium?.color ?? (isDark ? Colors.white70 : Colors.black87);
    final backgroundColor = AppTheme.getBackgroundColor(context);
    final accent = ref.watch(accentThemeProvider).color;

    double averageScore = 0.0;
    if (history.isNotEmpty) {
      final total = history.fold(0.0, (sum, item) => sum + item.healthScore);
      averageScore = total / history.length;
    }
    // Only use scoreColor when there are actual scans — otherwise hero looks red/ugly
    final scoreColor = history.isEmpty ? accent : AppTheme.scoreColor(averageScore, accent);

    return Scaffold(
      backgroundColor: backgroundColor,
      body: CustomScrollView(
        slivers: [
          // -- IMMERSIVE HERO HEADER --
          SliverToBoxAdapter(
            child: _HeroHeader(
              history: history,
              averageScore: averageScore,
              scoreColor: scoreColor,
              accent: accent,
              textColor: textColor,
              subTextColor: subTextColor,
              isDark: isDark,
              backgroundColor: backgroundColor,
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  const SizedBox(height: 28),

                  // -- STAT GRID --
                  _buildStatGrid(context, ref, history, accent, textColor, subTextColor, isDark, hasPro),

                  if (!hasPro) ...[
                    const SizedBox(height: 20),
                    _buildProBanner(context, accent, textColor),
                  ],

                  const SizedBox(height: 32),

                  // -- WEEKLY GOAL --
                  _buildSectionHeader('Weekly Goal', null, textColor),
                  const SizedBox(height: 14),
                  _buildWeeklyGoalCard(context, ref, history, accent, textColor, subTextColor, isDark),

                  const SizedBox(height: 32),

                  // -- WEEKLY ANALYTICS --
                  _buildSectionHeader('Weekly Insights', hasPro ? null : Icons.lock_rounded, textColor),
                  const SizedBox(height: 14),
                  _buildWeeklyGraph(context, history, accent, textColor, subTextColor, hasPro),

                  const SizedBox(height: 32),

                  // -- ACHIEVEMENTS --
                  _buildAchievementsSection(context, accent, textColor, subTextColor, isDark),

                  const SizedBox(height: 32),

                  // -- RECOMMENDATIONS (PRO) --
                  if (hasPro) ...[
                    _buildSectionHeader('Recommended for ${ref.watch(healthProfileProvider).label}', null, textColor),
                    const SizedBox(height: 14),
                    _buildRecommendationsList(context, ref, accent, textColor, subTextColor),
                    const SizedBox(height: 32),
                  ],

                  // -- FAVORITES --
                  if (history.any((e) => e.isFavorite)) ...[
                    _buildSectionHeader('Your Favorites', null, textColor),
                    const SizedBox(height: 14),
                    _buildFavoritesScroller(context, history, accent, textColor),
                    const SizedBox(height: 32),
                  ],

                  // -- RECENT SCANS --
                  if (history.isNotEmpty) ...[
                    _buildSectionHeader('Recent Scans', null, textColor),
                    const SizedBox(height: 14),
                    _buildRecentGrid(context, history, accent, textColor, subTextColor),
                  ],

                  if (!hasPro && !isLegacyFree && allHistory.length > 5) ...[
                    const SizedBox(height: 16),
                    _buildHistoryPaywallBanner(context, accent, allHistory.length - 5, isDark, textColor),
                  ],

                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -- 2x2 STAT GRID --
  Widget _buildStatGrid(BuildContext context, WidgetRef ref, List history,
      Color accent, Color textColor, Color subTextColor, bool isDark, bool hasPro) {
    final storage = ref.read(storageProvider.notifier);
    final count = history.length;
    final best = history.isEmpty ? 0.0 : storage.bestScore;
    final remaining = UsageService.getRemainingScans(hasPro);
    final streak = GamificationService.dailyStreak;

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: [
        _statGridCard(
          context, isDark,
          label: hasPro ? 'Scans Left' : 'Scans Left',
          value: hasPro ? '8' : remaining.toString(),
          icon: Icons.bolt_rounded,
          color: accent,
        ),
        _statGridCard(
          context, isDark,
          label: 'Total Scans',
          value: count.toString(),
          icon: Icons.qr_code_scanner_rounded,
          color: Colors.blueAccent,
        ),
        _statGridCard(
          context, isDark,
          label: 'Best Grade',
          value: count == 0 ? '–' : best.toStringAsFixed(1),
          icon: Icons.star_rounded,
          color: Colors.amber,
        ),
        _buildStreakCard(context, isDark, streak),
      ],
    );
  }

  Widget _statGridCard(BuildContext context, bool isDark, {
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.04)
            : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.2), width: 1.5),
        boxShadow: isDark ? null : [
          BoxShadow(color: color.withValues(alpha: 0.08), blurRadius: 16, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                  height: 1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  color: (Theme.of(context).textTheme.bodyMedium?.color ?? (isDark ? Colors.white70 : Colors.black87)).withValues(alpha: 0.55),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData? trailingIcon, Color textColor) {
    return Row(
      children: [
        Text(
          title,
          style: TextStyle(
            color: textColor,
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        if (trailingIcon != null) ...[
          const SizedBox(width: 8),
          Icon(trailingIcon, color: AppTheme.coralAction, size: 18),
        ],
      ],
    );
  }

  Widget _HeroHeader({
    required List history,
    required double averageScore,
    required Color scoreColor,
    required Color accent,
    required Color textColor,
    required Color subTextColor,
    required bool isDark,
    required Color backgroundColor,
  }) {
    final hasScans = history.isNotEmpty;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 60, 20, 28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scoreColor.withValues(alpha: isDark ? 0.25 : 0.12),
            backgroundColor,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            hasScans ? 'Your Health Score' : 'Welcome to Yuck!',
            style: TextStyle(color: subTextColor, fontSize: 14, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 4),
          Text(
            hasScans ? averageScore.toStringAsFixed(1) : 'Scan your first product',
            style: TextStyle(
              color: scoreColor,
              fontSize: hasScans ? 64 : 28,
              fontWeight: FontWeight.w900,
              letterSpacing: -2,
              height: 1,
            ),
          ),
          if (hasScans)
            Text(
              '${history.length} product${history.length == 1 ? '' : 's'} scanned',
              style: TextStyle(color: subTextColor, fontSize: 13),
            ),
        ],
      ),
    );
  }

  Widget _buildWeeklyGraph(BuildContext context, List history, Color accent,
      Color textColor, Color subTextColor, bool hasPro) {
    try {
      if (!hasPro) {
        return Container(
          height: 160,
          width: double.infinity,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accent.withValues(alpha: 0.15)),
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_rounded, color: accent, size: 32),
                const SizedBox(height: 8),
                Text('Upgrade to PRO for weekly analytics',
                    style: TextStyle(color: subTextColor, fontSize: 13)),
              ],
            ),
          ),
        );
      }
      if (history.isEmpty) {
        return Container(
          height: 120,
          width: double.infinity,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            child: Text('Scan products to see your weekly trend',
                style: TextStyle(color: subTextColor, fontSize: 13)),
          ),
        );
      }
      final now = DateTime.now();
      final spots = List.generate(7, (i) {
        final day = now.subtract(Duration(days: 6 - i));
        final dayItems = history.where((e) {
          final t = DateTime.fromMillisecondsSinceEpoch(e.timestamp);
          return t.year == day.year && t.month == day.month && t.day == day.day;
        }).toList();
        final avg = dayItems.isEmpty
            ? 0.0
            : dayItems.fold(0.0, (s, e) => s + e.healthScore) / dayItems.length;
        // Safe fallback for NaN or Infinity just in case
        return FlSpot(i.toDouble(), avg.isNaN || avg.isInfinite ? 0.0 : avg);
      });
      return SizedBox(
        height: 160,
        width: double.infinity,
        child: LineChart(
          LineChartData(
            gridData: FlGridData(show: false),
            titlesData: FlTitlesData(
              leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                    return Text(days[value.toInt() % 7],
                        style: TextStyle(color: subTextColor, fontSize: 11));
                  },
                ),
              ),
            ),
            borderData: FlBorderData(show: false),
            minY: 0,
            maxY: 10,
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: true,
                color: accent,
                barWidth: 3,
                dotData: FlDotData(show: false),
                belowBarData: BarAreaData(
                  show: true,
                  color: accent.withValues(alpha: 0.1),
                ),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      return SizedBox(
        height: 160,
        width: double.infinity,
        child: Center(child: Text('Graph Error', style: TextStyle(color: subTextColor))),
      );
    }
  }

  Widget _buildRecentGrid(BuildContext context, List history, Color accent,
      Color textColor, Color subTextColor) {
    final recent = history.take(6).toList();
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.6,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: recent.length,
      itemBuilder: (context, index) {
        final item = recent[index];
        final scoreColor = AppTheme.scoreColor(item.healthScore, accent);
        return GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ScanResultsScreen(
                productName: item.name,
                existingResult: item.aiResult,
                realImageUrl: item.imageUrl.isNotEmpty ? item.imageUrl : null,
              ),
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: scoreColor.withValues(alpha: 0.2)),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: (item.imageUrl.isNotEmpty && item.imageUrl.startsWith('http')) 
                        ? item.imageUrl 
                        : 'https://picsum.photos/seed/${Uri.encodeComponent(item.name)}/800/600',
                    fit: BoxFit.cover,
                    placeholder: (_, __) => _buildScanPlaceholder(scoreColor),
                    errorWidget: (_, __, ___) => _buildScanPlaceholder(scoreColor),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.8),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: scoreColor,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                item.healthScore.toStringAsFixed(1),
                                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildRecommendationsList(BuildContext context, WidgetRef ref,
      Color accent, Color textColor, Color subTextColor) {
    try {
      final asyncRecs = ref.watch(recommendationsProvider);
      return asyncRecs.when(
        data: (recs) {
          if (recs == null || recs.isEmpty) {
            return Text('No recommendations available.',
                style: TextStyle(color: subTextColor, fontSize: 13));
          }
          return Column(
            children: recs
                .take(3)
                .map((rec) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: accent.withValues(alpha: 0.15)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.recommend_rounded, color: accent, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              rec['name']?.toString() ?? 'Recommended item',
                              style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ))
                .toList(),
          );
        },
        loading: () => const CircularProgressIndicator(),
        error: (e, st) => const SizedBox.shrink(),
      );
    } catch (e) {
      return const SizedBox.shrink();
    }
  }

  Widget _buildAchievementBadge(Achievement achievement, bool isUnlocked, Color accent,
      Color textColor, Color subTextColor, bool isDark) {
    return AnimatedOpacity(
      opacity: isUnlocked ? 1.0 : 0.4,
      duration: const Duration(milliseconds: 300),
      child: Container(
        width: 80,
        margin: const EdgeInsets.only(right: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isUnlocked
                    ? accent.withValues(alpha: 0.15)
                    : Colors.grey.withValues(alpha: 0.1),
                border: Border.all(
                  color: isUnlocked ? accent : Colors.grey.withValues(alpha: 0.2),
                  width: 2,
                ),
              ),
              child: Center(
                child: Text(achievement.emoji, style: const TextStyle(fontSize: 24)),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              achievement.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(
                color: isUnlocked ? textColor : subTextColor,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStreakCard(BuildContext context, bool isDark, int streak) {
    final hasStreak = streak > 0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: hasStreak
            ? const LinearGradient(
                colors: [Color(0xFFFF8A65), Color(0xFFFF5252)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: hasStreak
            ? null
            : (isDark ? Colors.white.withValues(alpha: 0.04) : Colors.white),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: hasStreak ? Colors.transparent : Colors.deepOrange.withValues(alpha: 0.2),
            width: 1.5),
        boxShadow: hasStreak
            ? [
                BoxShadow(
                    color: Colors.deepOrange.withValues(alpha: 0.3),
                    blurRadius: 16,
                    offset: const Offset(0, 4))
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: hasStreak ? Colors.white.withValues(alpha: 0.2) : Colors.deepOrange.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.local_fire_department_rounded,
                color: hasStreak ? Colors.white : Colors.deepOrange, size: 18),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                hasStreak ? '$streak' : '–',
                style: TextStyle(
                  color: hasStreak ? Colors.white : Colors.deepOrange,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                  height: 1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Day Streak',
                style: TextStyle(
                  color: hasStreak
                      ? Colors.white.withValues(alpha: 0.9)
                      : (Theme.of(context).textTheme.bodyMedium?.color ?? (isDark ? Colors.white70 : Colors.black87)).withValues(alpha: 0.55),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProBanner(BuildContext context, Color accent, Color textColor) {
    return GestureDetector(
      onTap: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => const PaywallScreen())),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            colors: [
              accent.withValues(alpha: 0.18),
              AppTheme.coralAction.withValues(alpha: 0.18),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: accent.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.workspace_premium_rounded, color: accent, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Unlock PRO',
                      style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(
                    'Unlimited scans, AI dietitian, toxicity radar & more.',
                    style: TextStyle(color: textColor.withValues(alpha: 0.65), fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Icon(Icons.arrow_forward_ios_rounded, color: accent.withValues(alpha: 0.8), size: 14),
          ],
        ),
      ),
    );
  }

  Widget _renderLockedGraph(BuildContext context, bool isDark, Color accent) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Opacity(
          opacity: 0.06,
          child: LineChart(
            LineChartData(
              gridData: FlGridData(show: false),
              titlesData: FlTitlesData(show: false),
              borderData: FlBorderData(show: false),
              lineBarsData: [
                LineChartBarData(
                  spots: const [
                    FlSpot(0, 3), FlSpot(1, 5), FlSpot(2, 4),
                    FlSpot(3, 7), FlSpot(4, 6), FlSpot(5, 8), FlSpot(6, 5),
                  ],
                  isCurved: true,
                  color: accent,
                  barWidth: 3,
                  isStrokeCapRound: true,
                  dotData: FlDotData(show: false),
                  belowBarData: BarAreaData(show: true, color: accent.withValues(alpha: 0.15)),
                ),
              ],
            ),
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.1),
                shape: BoxShape.circle,
                border: Border.all(color: accent.withValues(alpha: 0.2)),
              ),
              child: Icon(Icons.lock_rounded, color: accent, size: 24),
            ),
            const SizedBox(height: 14),
            Text('Weekly Analytics',
                style: TextStyle(
                    color: Theme.of(context).textTheme.bodyLarge?.color ?? (isDark ? Colors.white : Colors.black),
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    letterSpacing: -0.3)),
            const SizedBox(height: 4),
            Text('Scan history over time',
                style: TextStyle(
                    color: (Theme.of(context).textTheme.bodyMedium?.color ?? (isDark ? Colors.white70 : Colors.black87)).withValues(alpha: 0.55),
                    fontSize: 13)),
          ],
        ),
      ],
    );
  }

  Widget _buildFavoritesScroller(BuildContext context, List history, Color accent, Color textColor) {
    final favorites = history.where((e) => e.isFavorite).toList();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SizedBox(
      height: 170,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: favorites.length,
        itemBuilder: (context, index) {
          final item = favorites[index];
          final scoreColor = AppTheme.scoreColor(item.healthScore, accent);
          return GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => ScanResultsScreen(
                      productName: item.productName,
                      existingResult: item.aiResult,
                      realImageUrl: item.imageUrl.isNotEmpty ? item.imageUrl : null)),
            ),
            child: Container(
              margin: const EdgeInsets.only(right: 14),
              width: 140,
              decoration: BoxDecoration(
                color: isDark ? AppTheme.cardDark : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: isDark ? Colors.white.withValues(alpha: 0.07) : const Color(0xFFE5E5EA)),
                boxShadow: isDark ? null : [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 12, offset: const Offset(0, 4)),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Column(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CachedNetworkImage(
                            imageUrl: (item.imageUrl.isNotEmpty && item.imageUrl.startsWith('http')) 
                                ? item.imageUrl 
                                : 'https://picsum.photos/seed/${Uri.encodeComponent(item.name)}/800/600',
                            fit: BoxFit.cover,
                            placeholder: (_, __) => _buildScanPlaceholder(scoreColor),
                            errorWidget: (_, __, ___) => _buildScanPlaceholder(scoreColor),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(10)),
                              child: Text(
                                item.healthScore.toStringAsFixed(1),
                                style: TextStyle(color: scoreColor, fontWeight: FontWeight.w900, fontSize: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        child: Center(
                          child: Text(
                            item.productName,
                            style: TextStyle(color: textColor, fontWeight: FontWeight.w700, fontSize: 12),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // -- BRANDED SCAN PLACEHOLDER --
  Widget _buildScanPlaceholder(Color color) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withValues(alpha: 0.15), color.withValues(alpha: 0.05)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.qr_code_scanner_rounded, color: color.withValues(alpha: 0.4), size: 36),
            const SizedBox(height: 6),
            Text('No Image', style: TextStyle(color: color.withValues(alpha: 0.3), fontSize: 10, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  // -- ACHIEVEMENTS --
  Widget _buildAchievementsSection(BuildContext context, Color accent,
      Color textColor, Color subTextColor, bool isDark) {
    final unlocked = GamificationService.unlockedAchievements;
    final locked = GamificationService.lockedAchievements;
    final progress = GamificationService.achievementProgress;
    final all = [...unlocked, ...locked];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Achievements',
                style: TextStyle(
                    color: textColor, fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${unlocked.length}/${GamificationService.allAchievements.length}',
                style: TextStyle(color: accent, fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06),
            color: accent,
            minHeight: 5,
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 110,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: all.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final achievement = all[index];
              final isUnlocked = unlocked.contains(achievement);
              return _buildAchievementBadge(achievement, isUnlocked, accent, textColor, subTextColor, isDark);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildWeeklyGoalCard(BuildContext context, WidgetRef ref,
      List history, Color accent, Color textColor, Color subTextColor, bool isDark) {
    final profile = ref.watch(healthProfileProvider);
    final goal = GoalsService.getCurrentGoal(profile);
    final progress = GoalsService.getGoalProgress(goal, history);
    final progressPercent = progress.clamp(0.0, 1.0);
    final isComplete = progressPercent >= 1.0;
    final goalColor = isComplete ? Colors.greenAccent.shade400 : accent;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            goalColor.withValues(alpha: 0.12),
            goalColor.withValues(alpha: 0.04),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: goalColor.withValues(alpha: isComplete ? 0.5 : 0.25), width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: goalColor.withValues(alpha: 0.3), blurRadius: 14, spreadRadius: 2),
              ],
            ),
            child: CircularPercentIndicator(
              radius: 36,
              lineWidth: 6,
              percent: progressPercent,
              center: Text(
                isComplete ? '?' : '${(progressPercent * 100).round()}%',
                style: TextStyle(
                  color: goalColor,
                  fontWeight: FontWeight.w900,
                  fontSize: isComplete ? 20 : 12,
                ),
              ),
              progressColor: goalColor,
              backgroundColor: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.06),
              circularStrokeCap: CircularStrokeCap.round,
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isComplete ? 'Goal Complete!' : 'Weekly Goal',
                  style: TextStyle(
                    color: goalColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  goal['name'] as String,
                  style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  goal['description'] as String,
                  style: TextStyle(color: subTextColor, fontSize: 12, height: 1.3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning ??';
    if (hour < 17) return 'Good afternoon ??';
    return 'Good evening ??';
  }

  Widget _buildHistoryPaywallBanner(BuildContext context, Color accent, int hiddenCount, bool isDark, Color textColor) {
    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const PaywallScreen()));
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accent.withValues(alpha: 0.3)),
          boxShadow: isDark ? null : [
            BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))
          ]
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.lock_rounded, color: accent, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Unlock Full History', style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 2),
                  Text('$hiddenCount older scans are hidden. Upgrade to PRO to view your complete scan history.', 
                    style: TextStyle(color: textColor.withValues(alpha: 0.6), fontSize: 13, height: 1.3)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward_ios_rounded, color: accent, size: 14),
          ],
        ),
      ),
    );
  }
}
