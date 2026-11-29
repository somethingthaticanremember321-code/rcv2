import re

with open('lib/screens/dashboard_screen.dart', 'r', encoding='utf-8') as f:
    content = f.read()

# 1. Add animate to HeroHeader
content = content.replace(
    'backgroundColor: backgroundColor,\n            ),',
    'backgroundColor: backgroundColor,\n            ).animate().fade(duration: 600.ms, curve: Curves.easeOutCubic).slideY(begin: 0.05, duration: 600.ms, curve: Curves.easeOutCubic),'
)

# 2. Add empty state overlay (The Walkthrough)
# We will inject _buildEmptyStateWalkthrough and change the build method.
empty_state_func = '''
  Widget _buildEmptyStateWalkthrough(BuildContext context, Color accent, Color textColor, Color subTextColor, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('See how it works', style: TextStyle(color: textColor, fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
        const SizedBox(height: 14),
        BouncyCard(
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('This is a mock sample! Scan a real product to get insights.')));
          },
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: accent.withOpacity(0.2)),
              boxShadow: [
                if (!isDark) BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))
              ]
            ),
            child: Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.redAccent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Center(
                    child: Text('2.5', style: TextStyle(color: Colors.redAccent, fontSize: 20, fontWeight: FontWeight.w900)),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Sample: Energy Drink', style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text('High sugar, artificial colors', style: TextStyle(color: subTextColor, fontSize: 13)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: subTextColor, size: 20),
              ],
            ),
          ),
        ),
        const SizedBox(height: 32),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                Icon(Icons.dashboard_customize_rounded, size: 48, color: accent.withOpacity(0.5)),
                const SizedBox(height: 16),
                Text(
                  'Your weekly stats, insights, and history will appear here once you start scanning.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: subTextColor, fontSize: 14, height: 1.4),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
'''
content = content.replace('Widget _buildStatGrid', empty_state_func + '\n  Widget _buildStatGrid')

# 3. Wrap sections in empty state
replacement_logic = '''
                  const SizedBox(height: 28),

                  if (history.isEmpty) ...[
                    _buildEmptyStateWalkthrough(context, accent, textColor, subTextColor, isDark),
                  ] else ...[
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
                  ],
'''

# Find the start of the sections and replace
import re
pattern = re.compile(r'const SizedBox\(height: 28\);\s*// -- STAT GRID --.*?const SizedBox\(height: 32\);', re.DOTALL)
content = pattern.sub(replacement_logic.strip(), content, count=1)

# 4. Change Welcome to Yuck! to Overview
content = content.replace("'Welcome to Yuck!'", "'Overview'")

# 5. Add BouncyCard import
content = "import '../widgets/bouncy_card.dart';\nimport 'package:flutter_animate/flutter_animate.dart';\n" + content

with open('lib/screens/dashboard_screen.dart', 'w', encoding='utf-8') as f:
    f.write(content)
print("Updated successfully")
