import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../providers/user_provider.dart';
import '../services/analytics_service.dart';
import '../services/translation_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui/score_badge.dart';
import 'paywall_screen.dart';

/// Editorial 5-step onboarding funnel handing cleanly into Step 6 (`PaywallScreen(isOnboarding: true)`).
/// Zero raw emoji slop, zero fake progress-bar theater, instant interactive value preview.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  static const int _totalSteps = 5;

  // Step 1 interactive preview state (false = Cereal Bar 24/100, true = Greek Yogurt 94/100)
  bool _showCleanDemo = false;

  // Step 2: Primary Health Goal
  String _selectedGoal = 'Lose Weight & Burn Stubborn Fat';

  // Step 3: Dietary Lifestyle
  String _selectedDiet = 'Clean & Whole Foods';

  // Step 4: Toxin Shield categories (4 enabled by default)
  final Set<String> _selectedToxins = {
    'Seed Oils & Industrial Fats',
    'Synthetic Dyes & Additives',
    'Endocrine & Hormone Disruptors',
    'Ultra-Processed Emulsifiers (Nova 4)',
  };

  @override
  void initState() {
    super.initState();
    AnalyticsService.logEvent('onboarding_start');
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _goals(String lang) => [
        {
          'id': 'Lose Weight & Burn Stubborn Fat',
          'title': TranslationService.tr(lang, 'ob_goal_1_title'),
          'desc': TranslationService.tr(lang, 'ob_goal_1_desc'),
          'icon': PhosphorIconsBold.scales,
        },
        {
          'id': 'All-Day High Energy & Focus',
          'title': TranslationService.tr(lang, 'ob_goal_2_title'),
          'desc': TranslationService.tr(lang, 'ob_goal_2_desc'),
          'icon': PhosphorIconsBold.lightning,
        },
        {
          'id': 'Detox & Clean Living',
          'title': TranslationService.tr(lang, 'ob_goal_3_title'),
          'desc': TranslationService.tr(lang, 'ob_goal_3_desc'),
          'icon': PhosphorIconsBold.leaf,
        },
        {
          'id': 'Heal Gut & Reduce Bloating',
          'title': TranslationService.tr(lang, 'ob_goal_4_title'),
          'desc': TranslationService.tr(lang, 'ob_goal_4_desc'),
          'icon': PhosphorIconsBold.shieldCheck,
        },
      ];

  List<Map<String, dynamic>> _diets(String lang) => [
        {
          'id': 'Clean & Whole Foods',
          'title': TranslationService.tr(lang, 'ob_diet_1_title'),
          'desc': TranslationService.tr(lang, 'ob_diet_1_desc'),
          'badge': TranslationService.tr(lang, 'ob_diet_1_badge'),
          'icon': PhosphorIconsBold.leaf,
        },
        {
          'id': '100% Seed Oil Free',
          'title': TranslationService.tr(lang, 'ob_diet_2_title'),
          'desc': TranslationService.tr(lang, 'ob_diet_2_desc'),
          'badge': TranslationService.tr(lang, 'ob_diet_2_badge'),
          'icon': PhosphorIconsBold.drop,
        },
        {
          'id': 'Keto / Low-Carb',
          'title': TranslationService.tr(lang, 'ob_diet_3_title'),
          'desc': TranslationService.tr(lang, 'ob_diet_3_desc'),
          'badge': TranslationService.tr(lang, 'ob_diet_3_badge'),
          'icon': PhosphorIconsBold.flame,
        },
        {
          'id': 'Gluten-Free / Celiac Safe',
          'title': TranslationService.tr(lang, 'ob_diet_4_title'),
          'desc': TranslationService.tr(lang, 'ob_diet_4_desc'),
          'badge': TranslationService.tr(lang, 'ob_diet_4_badge'),
          'icon': PhosphorIconsBold.grains,
        },
        {
          'id': '100% Plant-Based / Vegan',
          'title': TranslationService.tr(lang, 'ob_diet_5_title'),
          'desc': TranslationService.tr(lang, 'ob_diet_5_desc'),
          'badge': TranslationService.tr(lang, 'ob_diet_5_badge'),
          'icon': PhosphorIconsBold.plant,
        },
        {
          'id': 'No Restrictions / Clean Standard',
          'title': TranslationService.tr(lang, 'ob_diet_6_title'),
          'desc': TranslationService.tr(lang, 'ob_diet_6_desc'),
          'badge': TranslationService.tr(lang, 'ob_diet_6_badge'),
          'icon': PhosphorIconsBold.checkCircle,
        },
      ];

  List<Map<String, dynamic>> _toxins(String lang) => [
        {
          'id': 'Seed Oils & Industrial Fats',
          'title': TranslationService.tr(lang, 'ob_tox_1_title'),
          'desc': TranslationService.tr(lang, 'ob_tox_1_desc'),
          'icon': PhosphorIconsBold.drop,
        },
        {
          'id': 'Synthetic Dyes & Additives',
          'title': TranslationService.tr(lang, 'ob_tox_2_title'),
          'desc': TranslationService.tr(lang, 'ob_tox_2_desc'),
          'icon': PhosphorIconsBold.flask,
        },
        {
          'id': 'Endocrine & Hormone Disruptors',
          'title': TranslationService.tr(lang, 'ob_tox_3_title'),
          'desc': TranslationService.tr(lang, 'ob_tox_3_desc'),
          'icon': PhosphorIconsBold.warning,
        },
        {
          'id': 'Ultra-Processed Emulsifiers (Nova 4)',
          'title': TranslationService.tr(lang, 'ob_tox_4_title'),
          'desc': TranslationService.tr(lang, 'ob_tox_4_desc'),
          'icon': PhosphorIconsBold.factory,
        },
        {
          'id': 'Harmful Cosmetic Toxins',
          'title': TranslationService.tr(lang, 'ob_tox_5_title'),
          'desc': TranslationService.tr(lang, 'ob_tox_5_desc'),
          'icon': PhosphorIconsBold.sparkle,
        },
      ];

  String _localizedGoalTitle(String lang) {
    for (final g in _goals(lang)) {
      if (g['id'] == _selectedGoal) return g['title'] as String;
    }
    return _selectedGoal;
  }

  String _localizedDietTitle(String lang) {
    for (final d in _diets(lang)) {
      if (d['id'] == _selectedDiet) return d['title'] as String;
    }
    return _selectedDiet;
  }

  void _setLanguageLive(String code) {
    ref.read(languageProvider.notifier).state = code;
    if (Hive.isBoxOpen('settings')) {
      final box = Hive.box('settings');
      box.put('language', code);
      box.put('app_locale', code);
    }
  }

  void _nextStep() {
    if (_currentPage < _totalSteps - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _completeAndShowProShowcase();
    }
  }

  void _prevStep() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _completeAndShowProShowcase() async {
    final lang = ref.read(languageProvider);
    ref.read(userGoalProvider.notifier).state = _selectedGoal;
    final profile = _selectedGoal.contains('Weight') ? HealthProfile.weight : HealthProfile.wellness;
    ref.read(healthProfileProvider.notifier).state = profile;
    ref.read(userDietProvider.notifier).state = _selectedDiet;
    ref.read(languageProvider.notifier).state = lang;

    final List<String> blacklistItems = [];
    if (_selectedToxins.contains('Seed Oils & Industrial Fats')) {
      blacklistItems.addAll([
        'Canola Oil',
        'Palm Oil',
        'Soybean Oil',
        'Corn Oil',
        'Cottonseed Oil',
        'Rapeseed Oil',
        'Sunflower Oil',
      ]);
    }
    if (_selectedToxins.contains('Synthetic Dyes & Additives')) {
      blacklistItems.addAll([
        'Red 40',
        'Yellow 5',
        'Yellow 6',
        'Titanium Dioxide',
        'Blue 1',
        'BHT',
        'Aspartame',
        'High Fructose Corn Syrup',
      ]);
    }
    if (_selectedToxins.contains('Endocrine & Hormone Disruptors')) {
      blacklistItems.addAll(['BHA', 'BHT', 'Propylparaben', 'Phthalates', 'PFAS']);
    }
    if (_selectedToxins.contains('Ultra-Processed Emulsifiers (Nova 4)')) {
      blacklistItems.addAll([
        'Carrageenan',
        'Polysorbate 80',
        'Mono- and Diglycerides',
        'Carboxymethylcellulose',
        'Maltodextrin',
      ]);
    }
    if (_selectedToxins.contains('Harmful Cosmetic Toxins')) {
      blacklistItems.addAll(['Sodium Lauryl Sulfate', 'Fragrance', 'Parfum', 'Formaldehyde']);
    }

    if (Hive.isBoxOpen('settings')) {
      final box = Hive.box('settings');
      final Map<String, dynamic> updates = {
        'isFirstLaunch': false,
        'userGoal': _selectedGoal,
        'healthProfile': profile.name,
        'userDiet': _selectedDiet,
        'language': lang,
        'app_locale': lang,
      };

      if (blacklistItems.isNotEmpty) {
        final currentList = box.get('blacklist', defaultValue: '') as String;
        final existing = currentList
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toSet();
        existing.addAll(blacklistItems);
        final merged = existing.join(', ');
        updates['blacklist'] = merged;
        ref.read(blacklistProvider.notifier).state = merged;
      }

      box.putAll(updates);
    } else if (blacklistItems.isNotEmpty) {
      ref.read(blacklistProvider.notifier).state = blacklistItems.toSet().join(', ');
    }

    if (!mounted) return;
    AnalyticsService.logEvent('onboarding_completed', parameters: {
      'goal': _selectedGoal,
      'diet': _selectedDiet,
      'toxins_count': _selectedToxins.length,
      'language': lang,
    });

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const PaywallScreen(isOnboarding: true)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final isRtl = TranslationService.isRtl(lang);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = AppTheme.getBackgroundColor(context);
    final surface = isDark ? const Color(0xFF1B1B1F) : Colors.white;
    final divider = AppTheme.getDividerColor(context);
    final textPrimary = AppTheme.getTextPrimary(context);
    final textSecondary = AppTheme.getTextSecondary(context);

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: bg,
        body: SafeArea(
          child: Column(
            children: [
              // ── Top Chrome: Back + 5-Step Progress Segments + Live Language Switcher ──
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: Column(
                  children: [
                    Row(
                      children: [
                        if (_currentPage > 0)
                          IconButton(
                            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                            onPressed: _prevStep,
                            icon: Icon(
                              isRtl ? PhosphorIconsBold.arrowRight : PhosphorIconsBold.arrowLeft,
                              color: textPrimary,
                              size: 20,
                            ),
                            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                          )
                        else
                          const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Yuck!',
                            style: GoogleFonts.outfit(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ),
                        _buildLanguageSwitcher(lang, surface, divider, textPrimary, textSecondary),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: List.generate(_totalSteps, (index) {
                        final active = index <= _currentPage;
                        return Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            height: 4,
                            margin: EdgeInsets.only(right: index == _totalSteps - 1 ? 0 : 6),
                            decoration: BoxDecoration(
                              color: active
                                  ? (isDark ? AppTheme.mintFresh : AppTheme.scoreExcellentTextLight)
                                  : divider,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),

              // ── Step Content ──
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (idx) => setState(() => _currentPage = idx),
                  children: [
                    _buildStep1Preview(lang, surface, divider, textPrimary, textSecondary, isDark),
                    _buildStep2Goal(lang, surface, divider, textPrimary, textSecondary, isDark),
                    _buildStep3Diet(lang, surface, divider, textPrimary, textSecondary, isDark),
                    _buildStep4ToxinShield(lang, surface, divider, textPrimary, textSecondary, isDark),
                    _buildStep5Summary(lang, surface, divider, textPrimary, textSecondary, isDark),
                  ],
                ),
              ),

              // ── Primary Bottom CTA ──
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    key: const Key('ob_primary_cta'),
                    onPressed: _nextStep,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? AppTheme.primaryGreen : const Color(0xFF111114),
                      foregroundColor: isDark ? const Color(0xFF0A140E) : Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: Text(
                      _currentPage == _totalSteps - 1
                          ? TranslationService.tr(lang, 'ob_v4_btn_finish')
                          : TranslationService.tr(lang, 'ob_v4_btn_next'),
                      style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLanguageSwitcher(
    String currentLang,
    Color surface,
    Color divider,
    Color textPrimary,
    Color textSecondary,
  ) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: TranslationService.supportedLanguages.map((item) {
          final code = item['code']!;
          final selected = code == currentLang;
          return GestureDetector(
            onTap: () => _setLanguageLive(code),
            child: Container(
              constraints: const BoxConstraints(minWidth: 36, minHeight: 34),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppTheme.scoreExcellentTextLight : Colors.transparent,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                item['short']!,
                style: GoogleFonts.outfit(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : textSecondary,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildStep1Preview(
    String lang,
    Color surface,
    Color divider,
    Color textPrimary,
    Color textSecondary,
    bool isDark,
  ) {
    final score = _showCleanDemo ? 94 : 24;
    final title = _showCleanDemo
        ? TranslationService.tr(lang, 'ob_v4_demo_good')
        : TranslationService.tr(lang, 'ob_v4_demo_bad');
    final desc = _showCleanDemo
        ? TranslationService.tr(lang, 'ob_v4_demo_good_desc')
        : TranslationService.tr(lang, 'ob_v4_demo_bad_desc');

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppTheme.scoreExcellent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              TranslationService.tr(lang, 'ob_v4_step1_tag'),
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isDark ? AppTheme.mintFresh : AppTheme.scoreExcellentTextLight,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            TranslationService.tr(lang, 'ob_v4_step1_title'),
            style: AppTheme.editorialDisplayStyle(context, fontSize: 30, color: textPrimary),
          ),
          const SizedBox(height: 10),
          Text(
            TranslationService.tr(lang, 'ob_v4_step1_sub'),
            style: GoogleFonts.outfit(fontSize: 15, color: textSecondary, height: 1.45),
          ),
          const SizedBox(height: 22),

          // Live interactive card preview
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: divider, width: 1.2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _demoTabButton(
                        key: const Key('ob_live_demo_toggle_bad'),
                        label: TranslationService.tr(lang, 'ob_v4_demo_bad'),
                        selected: !_showCleanDemo,
                        accent: AppTheme.scoreBad,
                        divider: divider,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                        onTap: () => setState(() => _showCleanDemo = false),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _demoTabButton(
                        key: const Key('ob_live_demo_toggle_good'),
                        label: TranslationService.tr(lang, 'ob_v4_demo_good'),
                        selected: _showCleanDemo,
                        accent: AppTheme.scoreExcellent,
                        divider: divider,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                        onTap: () => setState(() => _showCleanDemo = true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 64,
                        height: 64,
                        color: const Color(0xFFF5F5F7),
                        padding: const EdgeInsets.all(4),
                        child: Image.asset(
                          _showCleanDemo
                              ? 'assets/images/ob_pack_chips.png'
                              : 'assets/images/ob_pack_cereal.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: GoogleFonts.outfit(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            desc,
                            style: GoogleFonts.outfit(
                              fontSize: 12.5,
                              color: textSecondary,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ScoreBadge(score: score, lang: lang, size: ScoreBadgeSize.small),
                  ],
                ),
                const SizedBox(height: 16),
                Divider(height: 1, color: divider),
                const SizedBox(height: 12),
                _previewFactRow(
                  label: TranslationService.tr(lang, 'row_additives'),
                  value: _showCleanDemo ? '0' : 'Red 40, BHT',
                  color: _showCleanDemo ? AppTheme.scoreExcellent : AppTheme.scoreBad,
                  textPrimary: textPrimary,
                ),
                const SizedBox(height: 8),
                _previewFactRow(
                  label: TranslationService.tr(lang, 'row_sugar'),
                  value: _showCleanDemo ? '0g' : '34g / 100g',
                  color: _showCleanDemo ? AppTheme.scoreExcellent : AppTheme.scorePoor,
                  textPrimary: textPrimary,
                ),
                const SizedBox(height: 8),
                _previewFactRow(
                  label: TranslationService.tr(lang, 'row_processing'),
                  value: _showCleanDemo ? 'NOVA 1' : 'NOVA 4',
                  color: _showCleanDemo ? AppTheme.scoreExcellent : AppTheme.scoreBad,
                  textPrimary: textPrimary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _demoTabButton({
    required Key key,
    required String label,
    required bool selected,
    required Color accent,
    required Color divider,
    required Color textPrimary,
    required Color textSecondary,
    required VoidCallback onTap,
  }) {
    return Material(
      key: key,
      color: selected ? accent.withValues(alpha: 0.14) : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? accent : divider, width: selected ? 1.5 : 1),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.outfit(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected ? textPrimary : textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _previewFactRow({
    required String label,
    required String value,
    required Color color,
    required Color textPrimary,
  }) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600, color: textPrimary),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w700, color: color),
        ),
      ],
    );
  }

  Widget _buildStep2Goal(
    String lang,
    Color surface,
    Color divider,
    Color textPrimary,
    Color textSecondary,
    bool isDark,
  ) {
    final goals = _goals(lang);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      children: [
        Text(
          TranslationService.tr(lang, 'ob_v4_step2_title'),
          style: AppTheme.editorialDisplayStyle(context, fontSize: 28, color: textPrimary),
        ),
        const SizedBox(height: 8),
        Text(
          TranslationService.tr(lang, 'ob_v4_step2_sub'),
          style: GoogleFonts.outfit(fontSize: 14.5, color: textSecondary, height: 1.45),
        ),
        const SizedBox(height: 20),
        ...goals.map((item) {
          final id = item['id'] as String;
          final selected = _selectedGoal == id;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _selectionTile(
              title: item['title'] as String,
              subtitle: item['desc'] as String,
              icon: item['icon'] as IconData,
              selected: selected,
              surface: surface,
              divider: divider,
              textPrimary: textPrimary,
              textSecondary: textSecondary,
              isDark: isDark,
              onTap: () => setState(() => _selectedGoal = id),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildStep3Diet(
    String lang,
    Color surface,
    Color divider,
    Color textPrimary,
    Color textSecondary,
    bool isDark,
  ) {
    final diets = _diets(lang);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      children: [
        Text(
          TranslationService.tr(lang, 'ob_v4_step3_title'),
          style: AppTheme.editorialDisplayStyle(context, fontSize: 28, color: textPrimary),
        ),
        const SizedBox(height: 8),
        Text(
          TranslationService.tr(lang, 'ob_v4_step3_sub'),
          style: GoogleFonts.outfit(fontSize: 14.5, color: textSecondary, height: 1.45),
        ),
        const SizedBox(height: 20),
        ...diets.map((item) {
          final id = item['id'] as String;
          final selected = _selectedDiet == id;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _selectionTile(
              title: item['title'] as String,
              subtitle: item['desc'] as String,
              badge: item['badge'] as String,
              icon: item['icon'] as IconData,
              selected: selected,
              surface: surface,
              divider: divider,
              textPrimary: textPrimary,
              textSecondary: textSecondary,
              isDark: isDark,
              onTap: () => setState(() => _selectedDiet = id),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildStep4ToxinShield(
    String lang,
    Color surface,
    Color divider,
    Color textPrimary,
    Color textSecondary,
    bool isDark,
  ) {
    final toxins = _toxins(lang);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                TranslationService.tr(lang, 'ob_v4_step4_title'),
                style: AppTheme.editorialDisplayStyle(context, fontSize: 28, color: textPrimary),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.scoreExcellent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${_selectedToxins.length} ${TranslationService.tr(lang, 'ob_v4_shields_active')}',
                style: GoogleFonts.outfit(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppTheme.mintFresh : AppTheme.scoreExcellentTextLight,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          TranslationService.tr(lang, 'ob_v4_step4_sub'),
          style: GoogleFonts.outfit(fontSize: 14.5, color: textSecondary, height: 1.45),
        ),
        const SizedBox(height: 20),
        ...toxins.map((item) {
          final id = item['id'] as String;
          final selected = _selectedToxins.contains(id);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _selectionTile(
              title: item['title'] as String,
              subtitle: item['desc'] as String,
              icon: item['icon'] as IconData,
              selected: selected,
              multiSelect: true,
              surface: surface,
              divider: divider,
              textPrimary: textPrimary,
              textSecondary: textSecondary,
              isDark: isDark,
              onTap: () {
                setState(() {
                  if (selected) {
                    _selectedToxins.remove(id);
                  } else {
                    _selectedToxins.add(id);
                  }
                });
              },
            ),
          );
        }),
      ],
    );
  }

  Widget _buildStep5Summary(
    String lang,
    Color surface,
    Color divider,
    Color textPrimary,
    Color textSecondary,
    bool isDark,
  ) {
    final activeGreen = isDark ? AppTheme.mintFresh : AppTheme.scoreExcellentTextLight;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: AppTheme.scoreExcellent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(PhosphorIconsBold.sealCheck, size: 16, color: activeGreen),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  TranslationService.tr(lang, 'ob_v4_ready_badge'),
                  style: GoogleFonts.outfit(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: activeGreen,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          TranslationService.tr(lang, 'ob_v4_step5_title'),
          style: AppTheme.editorialDisplayStyle(context, fontSize: 30, color: textPrimary),
        ),
        const SizedBox(height: 8),
        Text(
          TranslationService.tr(lang, 'ob_v4_step5_sub'),
          style: GoogleFonts.outfit(fontSize: 15, color: textSecondary, height: 1.45),
        ),
        const SizedBox(height: 22),

        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: divider, width: 1.2),
          ),
          child: Column(
            children: [
              _summaryRow(
                icon: PhosphorIconsBold.target,
                label: TranslationService.tr(lang, 'ob_v4_summary_goal'),
                value: _localizedGoalTitle(lang),
                activeGreen: activeGreen,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              Divider(height: 24, color: divider),
              _summaryRow(
                icon: PhosphorIconsBold.leaf,
                label: TranslationService.tr(lang, 'ob_v4_summary_diet'),
                value: _localizedDietTitle(lang),
                activeGreen: activeGreen,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              Divider(height: 24, color: divider),
              _summaryRow(
                icon: PhosphorIconsBold.shieldCheck,
                label: TranslationService.tr(lang, 'ob_v4_summary_shields'),
                value: _selectedToxins.isEmpty
                    ? TranslationService.tr(lang, 'ob_v4_none_selected')
                    : '${_selectedToxins.length} ${TranslationService.tr(lang, 'ob_v4_shields_active')}',
                activeGreen: activeGreen,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _summaryRow({
    required IconData icon,
    required String label,
    required String value,
    required Color activeGreen,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: activeGreen.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 20, color: activeGreen),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: GoogleFonts.outfit(fontSize: 12, color: textSecondary)),
              const SizedBox(height: 2),
              Text(
                value,
                style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700, color: textPrimary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _selectionTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool selected,
    required Color surface,
    required Color divider,
    required Color textPrimary,
    required Color textSecondary,
    required bool isDark,
    required VoidCallback onTap,
    String? badge,
    bool multiSelect = false,
  }) {
    final activeGreen = isDark ? AppTheme.mintFresh : AppTheme.scoreExcellentTextLight;
    return Material(
      color: selected ? activeGreen.withValues(alpha: isDark ? 0.14 : 0.08) : surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? activeGreen : divider,
              width: selected ? 1.6 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: selected ? activeGreen.withValues(alpha: 0.16) : AppTheme.getSurfaceColor(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: selected ? activeGreen : textSecondary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: GoogleFonts.outfit(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                        ),
                        if (badge != null && badge.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.getSurfaceColor(context),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              badge,
                              style: GoogleFonts.outfit(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: GoogleFonts.outfit(fontSize: 12.5, color: textSecondary, height: 1.35),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                selected
                    ? (multiSelect ? PhosphorIconsFill.checkSquare : PhosphorIconsFill.checkCircle)
                    : (multiSelect ? PhosphorIconsRegular.square : PhosphorIconsRegular.circle),
                size: 22,
                color: selected ? activeGreen : divider,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
