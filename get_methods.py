import re
with open('lib/screens/dashboard_screen.dart', 'r', encoding='utf-8') as f:
    text = f.read()

methods = re.findall(r'(?:Widget|String|void|List<.*?|bool) _[a-zA-Z0-9_]+\(', text)
print(list(set(methods)))
