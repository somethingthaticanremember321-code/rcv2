import re

with open('orig_app_theme.dart', 'r', encoding='utf-8') as f:
    orig = f.read()

# Extract from scoreColor to end of file
start = orig.find('static Color scoreColor(')
# I want all the methods: getBackgroundColor, statCardDecoration, glassDecoration, riskColor, novaColor, etc.
# Actually I'll just extract everything after static ThemeData darkTheme ends.

# Let's just find everything from static Color scoreColor( down to the end (excluding the last brace).
end_methods = orig[start:orig.rfind('}')]

with open('lib/theme/app_theme.dart', 'r', encoding='utf-8') as f:
    curr = f.read()

# I already have a scoreColor in my new app_theme.dart. Let's remove it and append the original ones.
curr = re.sub(r'static Color scoreColor\(.*?\}\n', '', curr, flags=re.DOTALL)

curr = curr.rsplit('}', 1)[0] + '\n' + end_methods + '\n}\n'

with open('lib/theme/app_theme.dart', 'w', encoding='utf-8') as f:
    f.write(curr)
print('Restored missing theme methods.')
