
# fix_dashboard.ps1
# Reconstructs dashboard_screen.dart by:
# 1. Keeping lines 1-136 (imports + class header + build method)
# 2. Keeping lines 210-251 (_buildStatGrid) with updated label
# 3. Inserting missing methods
# 4. Keeping single _buildStreakCard
# 5. Keeping all remaining good methods

$filePath = "lib\screens\dashboard_screen.dart"
$lines = Get-Content $filePath -Encoding UTF8

# Helper to get a range of lines (1-indexed)
function Get-Lines($arr, $start, $end) {
    return $arr[($start-1)..($end-1)]
}

# Part 1: Lines 1-136 (before first _buildStreakCard)
$part1 = Get-Lines $lines 1 136

# Part 2: Lines 210-251 (_buildStatGrid) - but update the label on line 229
$part2 = Get-Lines $lines 210 251
# Update the label for 'Scans Left'
$part2 = $part2 | ForEach-Object {
    if ($_ -match "^\s+label: 'Scans Left',$") {
        "          label: hasPro ? 'Scans Left' : (UsageService.getStreakBonusScans() > 0 ? 'Scans Left `u{1F525}+`${UsageService.getStreakBonusScans()}' : 'Scans Left'),"
    } else {
        $_
    }
}

# Part 3: _buildProBanner (lines 399-448)
$part3 = Get-Lines $lines 399 448

# Part 4: _renderLockedGraph (lines 523-579)
$part4 = Get-Lines $lines 523 579

# Part 5: _buildFavoritesScroller (lines 654-745)
$part5 = Get-Lines $lines 654 745

# Part 6: _buildScanPlaceholder (lines 820-842) + blank line before
$part6 = Get-Lines $lines 820 842

# Part 7: _buildAchievementsSection (lines 917-973)
$part7 = Get-Lines $lines 917 973

# Part 8: _buildWeeklyGoalCard (lines 1048-1129)
$part8 = Get-Lines $lines 1048 1129

# Part 9: _getGreeting and closing brace (lines 1204-1211)
$part9 = Get-Lines $lines 1204 1211

# The single _buildStreakCard (lines 137-208)
$streakCard = Get-Lines $lines 137 208

# Missing methods to insert
$missingMethods = @'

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
                  color: Theme.of(context).textTheme.bodyMedium!.color!.withValues(alpha: 0.55),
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
    if (!hasPro) {
      return Container(
        height: 160,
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
      return FlSpot(i.toDouble(), avg);
    });
    return SizedBox(
      height: 160,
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
              ),
            ),
          ),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scoreColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: scoreColor.withValues(alpha: 0.2)),
            ),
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
                  style: TextStyle(color: textColor, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRecommendationsList(BuildContext context, WidgetRef ref,
      Color accent, Color textColor, Color subTextColor) {
    final asyncRecs = ref.watch(recommendationsProvider);
    return asyncRecs.when(
      data: (recs) {
        if (recs.isEmpty) {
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
                            rec['name'] ?? '',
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
      error: (_, __) => const SizedBox.shrink(),
    );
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

'@

# Combine everything in order:
# 1. imports + build()
# 2. _buildStatGrid (with updated label)
# 3. missing methods (_statGridCard, _buildSectionHeader, _HeroHeader, _buildWeeklyGraph, _buildRecentGrid, _buildRecommendationsList, _buildAchievementBadge)
# 4. single _buildStreakCard
# 5. _buildProBanner
# 6. _renderLockedGraph
# 7. _buildFavoritesScroller
# 8. _buildScanPlaceholder
# 9. _buildAchievementsSection
# 10. _buildWeeklyGoalCard
# 11. _getGreeting + closing brace

$output = @()
$output += $part1
$output += ""
$output += $part2
$output += $missingMethods -split "`n"
$output += $streakCard
$output += ""
$output += $part3
$output += ""
$output += $part4
$output += ""
$output += $part5
$output += ""
$output += ""
$output += $part6
$output += ""
$output += $part7
$output += ""
$output += $part8
$output += ""
$output += $part9

# Write with UTF-8 encoding (no BOM)
$utf8NoBom = New-Object System.Text.UTF8Encoding $false
[System.IO.File]::WriteAllLines((Resolve-Path $filePath).Path, $output, $utf8NoBom)

Write-Host "Done! File written successfully."
Write-Host "Total lines: $($output.Count)"
