import re

# FIX MAIN.DART
with open('lib/main.dart', 'r', encoding='utf-8') as f:
    main = f.read()

# WillPopScope to PopScope (handling any whitespace)
main = re.sub(r"WillPopScope\(\s*onWillPop: \(\) async => false,\s*child: ", "PopScope(\n            canPop: false,\n            child: ", main)

with open('lib/main.dart', 'w', encoding='utf-8') as f:
    f.write(main)

# FIX DASHBOARD_SCREEN.DART
with open('lib/screens/dashboard_screen.dart', 'r', encoding='utf-8') as f:
    dash = f.read()

# Delete _buildEmptyStateWalkthrough
dash = re.sub(r"(?ms)\s*Widget _buildEmptyStateWalkthrough\(.*?\}\s*// -- STAT GRID --", "\n\n                  // -- STAT GRID --", dash)
# Alternative delete if the comment isn't there:
dash = re.sub(r"(?ms)\s*Widget _buildEmptyStateWalkthrough\(.*?\}\s*Widget _buildStatGrid", "\n  Widget _buildStatGrid", dash)

# Delete _getGreeting
dash = re.sub(r"(?ms)\s*String _getGreeting\(\).*?\}\s*// -- SECTION HEADER --", "\n\n  // -- SECTION HEADER --", dash)
dash = re.sub(r"(?ms)\s*String _getGreeting\(\).*?\}\s*Widget _buildSectionHeader", "\n  Widget _buildSectionHeader", dash)

# Delete _renderLockedGraph
dash = re.sub(r"(?ms)\s*Widget _renderLockedGraph\(.*?\}\s*Widget _buildFavoritesScroller", "\n  Widget _buildFavoritesScroller", dash)


with open('lib/screens/dashboard_screen.dart', 'w', encoding='utf-8') as f:
    f.write(dash)
print('Done aggressive cleanup.')
