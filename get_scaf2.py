with open('lib/screens/dashboard_screen.dart', 'r', encoding='utf-8') as f:
    text = f.read()

start = text.find('return Scaffold(')
if start != -1:
    with open('scaffold_temp.txt', 'w', encoding='utf-8') as f2:
        f2.write(text[start:start+1500])
