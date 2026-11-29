import re

with open('lib/main.dart', 'r', encoding='utf-8') as f:
    main = f.read()

# Replace Scaffold
scaffold_start = main.find('Scaffold(\n          extendBody: true,')
if scaffold_start == -1:
    scaffold_start = main.find('Scaffold(\n            extendBody: true,')

if scaffold_start != -1:
    scaffold_end = main.find('if (!_isDbReady)', scaffold_start)
    if scaffold_end != -1:
        new_scaffold = '''Scaffold(
          extendBody: true,
          body: IndexedStack(
            index: _currentIndex,
            children: _screens,
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(left: 24, right: 24, bottom: 24),
              child: Container(
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFF1C1C1E),
                  borderRadius: BorderRadius.circular(36),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildNavItem(0, PhosphorIcons.house(PhosphorIconsStyle.fill), 'Home', accent),
                    _buildNavItem(1, PhosphorIcons.clockCounterClockwise(PhosphorIconsStyle.fill), 'History', accent),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ScannerScreen()),
                        );
                      },
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.4),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(PhosphorIcons.scan(PhosphorIconsStyle.bold), color: Colors.white, size: 28),
                      ),
                    ),
                    _buildNavItem(2, PhosphorIcons.brain(PhosphorIconsStyle.fill), 'Dietitian', accent),
                    _buildNavItem(3, PhosphorIcons.gearSix(PhosphorIconsStyle.fill), 'Settings', accent),
                  ],
                ),
              ),
            ),
          ),
        ),
        '''
        main = main[:scaffold_start] + new_scaffold + main[scaffold_end:]

# Replace _buildNavItem definition
item_def = re.search(r'Widget _buildNavItem\(.*?return InkWell\(', main, re.DOTALL)
if item_def:
    new_item_def = '''Widget _buildNavItem(int index, IconData icon, String label, Color accent) {
    final isSelected = _currentIndex == index;
    // For this nav bar, icons are white when selected, and dim grey when unselected
    final color = isSelected ? Colors.white : Colors.white.withValues(alpha: 0.4);

    return InkWell('''
    main = main.replace(item_def.group(0), new_item_def)

with open('lib/main.dart', 'w', encoding='utf-8') as f:
    f.write(main)
print('Updated main.dart')
