import re

with open('lib/screens/settings_screen.dart', 'r', encoding='utf-8') as f:
    content = f.read()

# Fix the broken em-dash encoding
content = content.replace('\u00e2\u20ac\u201c', '-')
content = content.replace('\u00e2\u20ac\u201d', '-')
content = content.replace('\u00e2\u0080\u0093', '-')
content = content.replace('\u00e2\u0080\u0094', '-')

# Also try the raw mojibake pattern
for line_num, line in enumerate(content.split('\n'), 1):
    if 'smart swaps' in line:
        print(f"Line {line_num}: {repr(line.strip())}")

with open('lib/screens/settings_screen.dart', 'w', encoding='utf-8') as f:
    f.write(content)

print("Done!")
