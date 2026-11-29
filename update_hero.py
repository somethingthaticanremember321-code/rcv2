import re

with open('lib/screens/dashboard_screen.dart', 'r') as f:
    code = f.read()

if "import 'settings_screen.dart';" not in code:
    code = code.replace("import 'scan_results_screen.dart';", "import 'scan_results_screen.dart';\nimport 'settings_screen.dart';")

hero_old = '''    return Container(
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
              '\ product\ scanned',
              style: TextStyle(color: subTextColor, fontSize: 13),
            ),
        ],
      ),
    );'''

hero_new = '''    return Container(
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
    );'''

code = code.replace(hero_old, hero_new)

with open('lib/screens/dashboard_screen.dart', 'w') as f:
    f.write(code)
