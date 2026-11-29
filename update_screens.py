import re

with open('lib/main.dart', 'r', encoding='utf-8') as f:
    main = f.read()

main = main.replace('import ''screens/learn_screen.dart'';', 'import ''screens/settings_screen.dart'';')
main = main.replace('const LearnScreen()', 'const SettingsScreen()')

with open('lib/main.dart', 'w', encoding='utf-8') as f:
    f.write(main)
print('Updated main screens')
