import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../main.dart';
import '../providers/user_provider.dart';
import '../services/analytics_service.dart';
import '../services/translation_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui/score_badge.dart';

/// Fast 2-step onboarding funnel dropping straight into the live scanner camera
/// (or a 1-tap sample verdict) with 3 ad-free starter scans and zero cold paywall.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  static const int _totalSteps = 2;

  // Step 1 interactive preview state (false = Cereal Bar 24/100, true = Greek Yogurt 94/100)
  bool _showCleanDemo = false;

  static const List<String> _defaultShieldTokens = [
    'Canola Oil',
    'Palm Oil',
    'Soybean Oil',
    'Corn Oil',
    'Cottonseed Oil',
    'Rapeseed Oil',
    'Sunflower Oil',
    'Red 40',
    'Yellow 5',
    'Yellow 6',
    'Titanium Dioxide',
    'Blue 1',
    'BHA',
    'BHT',
    'Aspartame',
    'High Fructose Corn Syrup',
    'Propylparaben',
    'Phthalates',
    'PFAS',
    'Carrageenan',
    'Polysorbate 80',
    'Sodium Lauryl Sulfate',
    'Formaldehyde',
  ];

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
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } else {
      _completeOnboarding(openSample: false);
    }
  }

  void _prevStep() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _completeOnboarding({required bool openSample}) async {
    final lang = ref.read(languageProvider);
    ref.read(userGoalProvider.notifier).state = 'Detox & Clean Living';
    ref.read(healthProfileProvider.notifier).state = HealthProfile.wellness;
    ref.read(userDietProvider.notifier).state = 'Clean & Whole Foods';
    ref.read(languageProvider.notifier).state = lang;

    if (Hive.isBoxOpen('settings')) {
      final box = Hive.box('settings');
      final Map<String, dynamic> updates = {
        'isFirstLaunch': false,
        'privacyAccepted': true,
        'userGoal': 'Detox & Clean Living',
        'healthProfile': HealthProfile.wellness.name,
        'userDiet': 'Clean & Whole Foods',
        'language': lang,
        'app_locale': lang,
      };

      final currentList = box.get('blacklist', defaultValue: '') as String;
      final existing = currentList
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toSet();
      existing.addAll(_defaultShieldTokens);
      final merged = existing.join(', ');
      updates['blacklist'] = merged;
      ref.read(blacklistProvider.notifier).state = merged;
      await box.putAll(updates);
    } else {
      ref.read(blacklistProvider.notifier).state = _defaultShieldTokens.join(', ');
    }

    if (!mounted) return;
    AnalyticsService.logEvent('onboarding_completed', parameters: {
      'steps': _totalSteps,
      'sample_scan': openSample,
      'language': lang,
    });

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => AppShell(
          initialIndex: openSample ? 0 : 2,
          openSampleOnLaunch: openSample,
        ),
      ),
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
              // Top bar: Back + 2-step progress + live language switcher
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

              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (idx) => setState(() => _currentPage = idx),
                  children: [
                    _buildStep1Preview(lang, surface, divider, textPrimary, textSecondary, isDark),
                    _buildStep2ReadyCamera(lang, surface, divider, textPrimary, textSecondary, isDark),
                  ],
                ),
              ),

              // Primary bottom CTA + 1-tap sample scan
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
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
                              ? 'Start Scanning'
                              : TranslationService.tr(lang, 'ob_v4_btn_next'),
                          style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      key: const Key('ob_try_sample_btn'),
                      onPressed: () => _completeOnboarding(openSample: true),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(160, 44),
                        foregroundColor: textSecondary,
                      ),
                      child: Text(
                        'Try a sample scan',
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppTheme.mintFresh : AppTheme.scoreExcellentTextLight,
                        ),
                      ),
                    ),
                  ],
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

  Widget _buildStep2ReadyCamera(
    String lang,
    Color surface,
    Color divider,
    Color textPrimary,
    Color textSecondary,
    bool isDark,
  ) {
    final activeGreen = isDark ? AppTheme.mintFresh : AppTheme.scoreExcellentTextLight;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      children: [
        Center(
          child: Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: surface,
              shape: BoxShape.circle,
              border: Border.all(color: divider, width: 1.2),
            ),
            child: Icon(
              PhosphorIconsBold.barcode,
              size: 38,
              color: activeGreen,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Scan your first item in 1 second',
          textAlign: TextAlign.center,
          style: AppTheme.editorialDisplayStyle(context, fontSize: 28, color: textPrimary),
        ),
        const SizedBox(height: 10),
        Text(
          'Point at any food or skincare barcode or nutrition label — 3 free scans included, zero login.',
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(fontSize: 15, color: textSecondary, height: 1.45),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: divider, width: 1.2),
          ),
          child: Column(
            children: [
              _summaryRow(
                icon: PhosphorIconsBold.barcode,
                label: 'Instant Food & Skincare Scores',
                value: '0-100 ratings backed by nutrition & INCI rules',
                activeGreen: activeGreen,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              Divider(height: 22, color: divider),
              _summaryRow(
                icon: PhosphorIconsBold.shieldCheck,
                label: 'Seed Oil, Dye & Toxin Shields',
                value: 'Active automatically — customize anytime in Settings',
                activeGreen: activeGreen,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              Divider(height: 22, color: divider),
              _summaryRow(
                icon: PhosphorIconsBold.camera,
                label: 'Back-Label OCR Backup',
                value: '1-tap label scan when a barcode is missing',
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
              Text(
                label,
                style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w700, color: textPrimary),
              ),
              const SizedBox(height: 2),
              Text(value, style: GoogleFonts.outfit(fontSize: 12.5, color: textSecondary)),
            ],
          ),
        ),
      ],
    );
  }
}
