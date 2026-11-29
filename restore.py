import re
with open('orig_dash.dart', 'r', encoding='utf-8') as f:
    orig = f.read()

# Extract from _renderLockedGraph to end of _buildScanPlaceholder
match = re.search(r'(Widget _renderLockedGraph.*?Widget _buildScanPlaceholder.*?return Container.*?\n  })', orig, re.DOTALL)
if match:
    methods = match.group(1)
    
    with open('lib/screens/dashboard_screen.dart', 'r', encoding='utf-8') as f:
        curr = f.read()
    
    # insert before the last closing brace
    curr = curr.rsplit('}', 1)[0] + '\n' + methods + '\n}\n'
    
    with open('lib/screens/dashboard_screen.dart', 'w', encoding='utf-8') as f:
        f.write(curr)
    print("Methods restored.")
else:
    print("Failed to find methods.")
