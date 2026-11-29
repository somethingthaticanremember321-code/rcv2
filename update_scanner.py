import re

with open('lib/screens/scanner_screen.dart', 'r', encoding='utf-8') as f:
    text = f.read()

# Replace the old toggle hidden in the app bar actions
old_actions = r'actions: \[\s*if \(kDebugMode\).*?\]'
text = re.sub(old_actions, 'actions: [\n          if (kDebugMode)\n            IconButton(\n              icon: const Icon(Icons.bug_report, color: Colors.white),\n              onPressed: () => _processDebugImage(),\n            ),\n        ]', text, flags=re.DOTALL)

# Insert the animated pill toggle into the Stack
pill_toggle = '''
            // NIXXIO PILL TOGGLE
            Positioned(
              top: MediaQuery.of(context).padding.top + 60,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildPillOption('Food', !_isCosmeticMode, accent, () {
                        setState(() => _isCosmeticMode = false);
                      }),
                      _buildPillOption('Cosmetic', _isCosmeticMode, accent, () {
                        setState(() => _isCosmeticMode = true);
                      }),
                    ],
                  ),
                ),
              ),
            ),
'''

# We need to insert this into the Stack where the scanner view is built.
stack_end = text.find('// -- SCANNING OVERLAY --')
if stack_end != -1:
    text = text[:stack_end] + pill_toggle + '\n' + text[stack_end:]

# Add _buildPillOption
pill_helper = '''
  Widget _buildPillOption(String text, bool isSelected, Color accent, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? accent : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white70,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
'''

# Add pill helper at the end of the class
text = text.rsplit('}', 1)[0] + pill_helper + '\n}\n'

with open('lib/screens/scanner_screen.dart', 'w', encoding='utf-8') as f:
    f.write(text)
print("Scanner updated")
