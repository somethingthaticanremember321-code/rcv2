import re

# FIX MAIN.DART
with open('lib/main.dart', 'r', encoding='utf-8') as f:
    main = f.read()

main = re.sub(r"import 'screens/settings_screen.dart';\n", "", main)
main = re.sub(r"import 'package:firebase_messaging/firebase_messaging.dart';\n", "", main)
main = main.replace("anonKey:", "publishableKey:")
main = main.replace(".withOpacity(", ".withValues(alpha: ")
# WillPopScope to PopScope
main = main.replace("WillPopScope(\n            onWillPop: () async => false,\n            child: ", "PopScope(\n            canPop: false,\n            child: ")

with open('lib/main.dart', 'w', encoding='utf-8') as f:
    f.write(main)

# FIX DASHBOARD_SCREEN.DART
with open('lib/screens/dashboard_screen.dart', 'r', encoding='utf-8') as f:
    dash = f.read()

dash = re.sub(r"import '../providers/shopping_list_provider.dart';\n", "", dash)
dash = re.sub(r"import 'dart:ui';\n", "", dash)
dash = dash.replace(".withOpacity(", ".withValues(alpha: ")
dash = dash.replace("_HeroHeader", "_heroHeader")

# Fix unnecessary null check around line 603
dash = re.sub(r"if \(history == null\) return const SizedBox\(\);", "", dash)

# Remove _renderLockedGraph
dash = re.sub(r"(?ms)\s*Widget _renderLockedGraph\(.*?return Container\(.*?\);.*?\}", "", dash)

# Remove _getGreeting
dash = re.sub(r"(?ms)\s*String _getGreeting\(\).*?return 'Good evening ??';.*?\}", "", dash)

with open('lib/screens/dashboard_screen.dart', 'w', encoding='utf-8') as f:
    f.write(dash)
print('Done fixing bugs.')
