with open('lib/screens/dashboard_screen.dart', 'r', encoding='utf-8') as f:
    lines = f.readlines()
for i, line in enumerate(lines):
    if "Widget build(BuildContext context)" in line:
        print("".join(lines[i-2:i+25]))
        break
