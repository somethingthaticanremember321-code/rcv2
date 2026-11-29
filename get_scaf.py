with open('lib/screens/dashboard_screen.dart', 'r', encoding='utf-8') as f:
    text = f.read()

start = text.find('return Scaffold(')
if start != -1:
    print(text[start:start+1000])
