import sys

with open('lib/screens/scan_results_screen.dart', 'r', encoding='utf-8') as f:
    lines = f.readlines()

out_lines = []
skip = False

ad_features_count = 0
ads_service_count = 0

for i in range(len(lines)):
    line = lines[i]
    
    # Remove duplicate imports
    if "import '../services/ads_service.dart';" in line:
        ads_service_count += 1
        if ads_service_count > 1:
            continue
            
    # Remove duplicate adUnlockedFeatures
    if "Set<String> _adUnlockedFeatures" in line:
        ad_features_count += 1
        if ad_features_count > 1:
            continue
            
    # Fix the invocation
    if "? _buildLockedSection(" in line and "'Red Flags', AppTheme.coralAction, context)" in lines[i+1]:
        out_lines.append(line.replace("? _buildLockedSection(", "? _buildLockedSection('Red Flags', "))
        continue
        
    # Replace the method body
    if "Widget _buildLockedSection(" in line:
        skip = True
        
        # Inject our new method and dialog
        out_lines.append('''  Widget _buildLockedSection(String featureName, String title, Color color, BuildContext context) {
    if (_adUnlockedFeatures.contains(featureName)) {
      return const SizedBox.shrink(); 
    }

    return GestureDetector(
      onTap: () {
        if (featureName == 'AI Dietitian') {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const PaywallScreen()));
        } else {
          _showUnlockOptionsDialog(featureName, color);
        }
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
      child: Column(
        children: [
          Icon(Icons.lock_rounded, color: color, size: 32),
          const SizedBox(height: 12),
          Text(title,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          Text(
            featureName == 'AI Dietitian' 
                ? 'Upgrade to PRO to unlock this feature.'
                : 'Upgrade to PRO or watch an ad to unlock.',
              style:
                  TextStyle(color: color.withValues(alpha: 0.8), fontSize: 13)),
          const SizedBox(height: 12),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: color, foregroundColor: Colors.black),
            onPressed: () {
              if (featureName == 'AI Dietitian') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const PaywallScreen()));
              } else {
                _showUnlockOptionsDialog(featureName, color);
              }
            },
            child: Text(featureName == 'AI Dietitian' ? 'Upgrade Now' : 'Unlock Feature',
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      ),
    );
  }

  void _showUnlockOptionsDialog(String featureName, Color accentColor) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),
              Icon(Icons.lock_open_rounded, color: accentColor, size: 48),
              const SizedBox(height: 16),
              Text(
                'Unlock ' + featureName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'You can unlock this feature for this scan by watching a quick ad, or upgrade to PRO for unlimited access.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 32),
              
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white10,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.play_circle_filled_rounded),
                  label: Text(AdsService.isAdReady ? 'Watch Ad to Unlock' : 'Ad loading...', 
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  onPressed: () {
                    if (!AdsService.isAdReady) return;
                    Navigator.pop(context);
                    AdsService.showRewardedAd(
                      onRewardEarned: () {
                        setState(() {
                          _adUnlockedFeatures.add(featureName);
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(featureName + ' Unlocked!'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      },
                      onAdClosed: () {
                      }
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.star_rounded),
                  label: const Text('Upgrade to PRO', 
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const PaywallScreen()));
                  },
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }
''')
        continue
        
    if skip and "Widget _buildRedFlags(" in line:
        skip = False
        
    if not skip:
        out_lines.append(line)

with open('lib/screens/scan_results_screen.dart', 'w', encoding='utf-8') as f:
    f.writelines(out_lines)
print("done")
