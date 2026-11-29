with open('lib/screens/dashboard_screen.dart', 'r') as f:
    code = f.read()

start_str = "    return Container("
end_str = "  }\n\n  Widget _buildStatGrid("

start_idx = code.find(start_str)
end_idx = code.find(end_str)

if start_idx != -1 and end_idx != -1:
    new_hero = '''    return Container(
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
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
                    '\ product\ scanned',
                    style: TextStyle(color: subTextColor, fontSize: 13),
                  ),
              ],
            ),
          ),
          Builder(
            builder: (ctx) => IconButton(
              icon: Icon(Icons.settings_rounded, color: textColor),
              onPressed: () {
                Navigator.push(
                  ctx,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
              },
            ),
          ),
        ],
      ),
    );
'''
    code = code[:start_idx] + new_hero + code[end_idx:]

with open('lib/screens/dashboard_screen.dart', 'w') as f:
    f.write(code)
