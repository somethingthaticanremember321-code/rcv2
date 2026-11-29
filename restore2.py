import subprocess
import re

orig = subprocess.check_output(['git', 'show', 'HEAD:lib/screens/dashboard_screen.dart']).decode('utf-8', errors='ignore')

match = re.search(r'(Widget _renderLockedGraph.*?Widget _buildScanPlaceholder.*?return Container.*?\n  })', orig, re.DOTALL)
if match:
    methods = match.group(1)
    
    with open('lib/screens/dashboard_screen.dart', 'r', encoding='utf-8') as f:
        curr = f.read()
    
    # insert before the last closing brace
    curr = curr.rsplit('}', 1)[0] + '\n' + methods + '\n}\n'
    
    # Also I need to make sure _getGreeting is removed because I had another warning for it.
    curr = re.sub(r"(?ms)\s*String _getGreeting\(\).*?return 'Good evening ??';.*?\}", "", curr)

    with open('lib/screens/dashboard_screen.dart', 'w', encoding='utf-8') as f:
        f.write(curr)
    print("Methods restored.")
else:
    print("Failed to match.")
