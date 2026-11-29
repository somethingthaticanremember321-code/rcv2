import re

with open('lib/screens/dashboard_screen.dart', 'r', encoding='utf-8') as f:
    dash = f.read()

dash = dash.replace("barcode: item.barcode,", "barcode: '',")
dash = dash.replace("isCosmetic: item.isCosmetic,", "isCosmetic: false,")
dash = dash.replace("item.isCosmetic ? 'Cosmetic Scan' : 'Food Scan'", "'Food Scan'")

with open('lib/screens/dashboard_screen.dart', 'w', encoding='utf-8') as f:
    f.write(dash)

print('Fixed ScanItem errors')
