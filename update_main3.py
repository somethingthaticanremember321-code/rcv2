with open('lib/main.dart', 'r') as f:
    code = f.read()

code = code.replace("SettingsScreen(),", "LearnScreen(),")

with open('lib/main.dart', 'w') as f:
    f.write(code)
