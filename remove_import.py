with open('lib/screens/dashboard_screen.dart', 'r', encoding='utf-8') as f:
    dash = f.read()

dash = dash.replace("import '../services/offline_db_service.dart';", "")

with open('lib/screens/dashboard_screen.dart', 'w', encoding='utf-8') as f:
    f.write(dash)
