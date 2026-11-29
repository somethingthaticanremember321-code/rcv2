import re

with open('lib/main.dart', 'r') as f:
    code = f.read()

# Replace imports
code = code.replace("import 'screens/settings_screen.dart';", "import 'screens/settings_screen.dart';\nimport 'widgets/glass_nav_bar.dart';")

screens_old = '''    final List<Widget> _screens = const [
      DashboardScreen(),
      HistoryScreen(),
      DietitianScreen(),
      SettingsScreen(),
    ];'''

screens_new = '''    final List<Widget> _screens = const [
      DashboardScreen(),
      HistoryScreen(),
      DietitianScreen(),
      LearnScreen(),
    ];'''
code = code.replace(screens_old, screens_new)

# Replace the build method
start_str = "  @override\n  Widget build(BuildContext context) {"
end_str = "if (!_isDbReady)"

start_idx = code.find(start_str)
end_idx = code.find(end_str)

if start_idx != -1 and end_idx != -1:
    new_build = '''  @override
  Widget build(BuildContext context) {
    final accent = ref.watch(accentThemeProvider).color;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      children: [
        Scaffold(
          extendBody: true,
          body: IndexedStack(
            index: _currentIndex,
            children: _screens,
          ),
          bottomNavigationBar: GlassNavBar(
            currentIndex: _currentIndex,
            onTap: (i) {
              if (i == 4) {
                // Scan tab - push full screen
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ScannerScreen()),
                );
              } else {
                setState(() => _currentIndex = i < 4 ? i : _currentIndex);
                AnalyticsService.logScreenView(_screenNames[_currentIndex]);
              }
            },
          ),
        ),
        '''
    code = code[:start_idx] + new_build + code[end_idx:]

with open('lib/main.dart', 'w') as f:
    f.write(code)
