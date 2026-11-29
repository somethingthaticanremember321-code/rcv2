import subprocess
import re

orig = subprocess.check_output(['git', 'show', 'HEAD:lib/theme/app_theme.dart']).decode('utf-8')

# Grab everything from scoreColor to the end
start = orig.find('static Color scoreColor(')
end_methods = orig[start:orig.rfind('}')]

with open('lib/theme/app_theme.dart', 'r', encoding='utf-8') as f:
    curr = f.read()

curr = re.sub(r'\s*static Color scoreColor\(.*?\}\n', '', curr, flags=re.DOTALL)
curr = curr.rsplit('}', 1)[0] + '\n' + end_methods + '\n}\n'

# I also need lightSurface which was removed.
# And lightBackground etc. Let's just put them back at the top of the class.
constants = '''
  static const Color lightBackground = Color(0xFFF5F5F7);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightText = Color(0xFF1C1C1E);
  static const Color lightTextSecondary = Color(0xFF8E8E93);
'''
curr = curr.replace('class AppTheme {\n', 'class AppTheme {\n' + constants)

with open('lib/theme/app_theme.dart', 'w', encoding='utf-8') as f:
    f.write(curr)
print('Restored missing theme methods.')
