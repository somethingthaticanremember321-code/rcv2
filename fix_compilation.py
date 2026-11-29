import re

# Fix dashboard_screen.dart
with open('lib/screens/dashboard_screen.dart', 'r', encoding='utf-8') as f:
    dash = f.read()

dash = dash.replace("import '../providers/storage_provider.dart';", "import '../services/storage_service.dart';\nimport '../services/offline_db_service.dart';\nimport '../services/user_provider.dart'; // or wherever userPlanProvider is")
dash = dash.replace("import '../models/scan_result.dart';", "import '../models/scan_item.dart';")
dash = dash.replace("ScanResult item", "ScanItem item")
dash = dash.replace("const Icon(PhosphorIcons", "Icon(PhosphorIcons")

# Add missing userPlanProvider import if needed. Wait, I don't use userPlanProvider in the new dashboard! So I don't need it.
dash = dash.replace("import '../services/user_provider.dart'; // or wherever userPlanProvider is", "")

with open('lib/screens/dashboard_screen.dart', 'w', encoding='utf-8') as f:
    f.write(dash)

# Fix main.dart
with open('lib/main.dart', 'r', encoding='utf-8') as f:
    main = f.read()

main = main.replace("const Icon(PhosphorIcons", "Icon(PhosphorIcons")

with open('lib/main.dart', 'w', encoding='utf-8') as f:
    f.write(main)

print('Fixed const and import errors')
