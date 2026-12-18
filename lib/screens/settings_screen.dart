import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:purchases_ui_flutter/purchases_ui_flutter.dart';

import '../constants/app_info.dart';
import '../providers/skin_profile_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/user_provider.dart';
import '../services/feedback_service.dart';
import '../services/revenuecat_service.dart';
import '../models/product_verdict.dart';
import '../services/reviewer_access_service.dart';
import '../services/translation_service.dart';
import '../theme/app_theme.dart';
import '../widgets/sheet/score_info_sheet.dart';
import '../widgets/ui/feedback_sheet.dart';
import 'dietitian_screen.dart';
import 'learn_screen.dart';
import 'monthly_report_screen.dart';
import 'paywall_screen.dart';
import 'privacy_modal.dart';
import 'weekly_report_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late bool _usePerServing;
  late bool _showFunnyComments;

  @override
  void initState() {
    super.initState();
    _loadLocalSettings();
  }

  void _loadLocalSettings() {
    try {
      if (Hive.isBoxOpen('settings')) {
        final box = Hive.box('settings');
        _usePerServing = box.get('usePerServing', defaultValue: false);
        _showFunnyComments = box.get('showFunnyComments', defaultValue: true);
      } else {
        _usePerServing = false;
        _showFunnyComments = true;
      }
    } catch (_) {
      _usePerServing = false;
      _showFunnyComments = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentAccent = ref.watch(accentThemeProvider);
    final accent = currentAccent.color;
    final currentProfile = ref.watch(healthProfileProvider);
    final currentSkinProfile = ref.watch(skinProfileProvider);
    final themeMode = ref.watch(themeModeProvider);
    final language = ref.watch(languageProvider);
    final aiPersonality = ref.watch(aiPersonalityProvider);
    final blacklist = ref.watch(blacklistProvider);
    final userPlan = ref.watch(userPlanProvider);
    final hasPro = userPlan != UserPlan.free;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = AppTheme.getTextPrimary(context);
    final textSecondary = AppTheme.getTextSecondary(context);
    final surfaceColor = AppTheme.getSurfaceColor(context);
    final dividerColor = AppTheme.getDividerColor(context);

    final box = Hive.isBoxOpen('settings') ? Hive.box('settings') : null;
    final diet = box?.get('diet', defaultValue: 'None') as String? ?? 'None';

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(context),
      appBar: AppBar(
        title: Text(
          TranslationService.tr(language, 'settings_title'),
          style: GoogleFonts.outfit(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
        backgroundColor: AppTheme.getBackgroundColor(context),
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          // ── 1. PROFILE SECTION ──
          _buildSectionHeader(TranslationService.tr(language, 'settings_profile_section'), textSecondary),
          const SizedBox(height: 8),
          _buildCard(
            surfaceColor: surfaceColor,
            dividerColor: dividerColor,
            children: [
              _buildListRow(
                icon: PhosphorIcons.target(PhosphorIconsStyle.bold),
                title: TranslationService.tr(language, 'health_goal'),
                subtitle: currentProfile.label,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                accent: accent,
                onTap: () => _showHealthGoalPicker(context, currentProfile, textPrimary, textSecondary, surfaceColor, dividerColor, accent),
              ),
              Divider(height: 1, color: dividerColor),
              _buildListRow(
                icon: PhosphorIcons.forkKnife(PhosphorIconsStyle.bold),
                title: 'Dietary Preference',
                subtitle: diet,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                accent: accent,
                onTap: () => _showDietPicker(context, diet, textPrimary, textSecondary, surfaceColor, dividerColor, accent),
              ),
              Divider(height: 1, color: dividerColor),
              _buildListRow(
                icon: PhosphorIcons.drop(PhosphorIconsStyle.bold),
                title: TranslationService.tr(language, 'your_skin_type'),
                subtitle: currentSkinProfile.label,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                accent: accent,
                onTap: () => _showSkinProfilePicker(context, currentSkinProfile, textPrimary, textSecondary, surfaceColor, dividerColor, accent),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // ── 2. APP SETTINGS SECTION ──
          _buildSectionHeader(TranslationService.tr(language, 'settings_app_section'), textSecondary),
          const SizedBox(height: 8),
          _buildCard(
            surfaceColor: surfaceColor,
            dividerColor: dividerColor,
            children: [
              // Language
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Icon(PhosphorIcons.globe(PhosphorIconsStyle.bold), color: accent, size: 20),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        TranslationService.tr(language, 'app_language'),
                        style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w600, color: textPrimary),
                      ),
                    ),
                    DropdownButton<String>(
                      value: language,
                      underline: const SizedBox.shrink(),
                      dropdownColor: surfaceColor,
                      icon: Icon(PhosphorIcons.caretDown(PhosphorIconsStyle.bold), size: 16, color: textSecondary),
                      items: const [
                        DropdownMenuItem(value: 'en', child: Text('🇺🇸 English')),
                        DropdownMenuItem(value: 'ar', child: Text('🇸🇦 العربية')),
                        DropdownMenuItem(value: 'es', child: Text('🇪🇸 Español')),
                        DropdownMenuItem(value: 'tr', child: Text('🇹🇷 Türkçe')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          ref.read(languageProvider.notifier).state = val;
                          if (Hive.isBoxOpen('settings')) {
                            Hive.box('settings').put('language', val);
                            Hive.box('settings').put('app_locale', val);
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: dividerColor),
              // Theme Mode
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      TranslationService.tr(language, 'theme_mode'),
                      style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w600, color: textPrimary),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _themeOption('system', TranslationService.tr(language, 'system_theme'), themeMode == ThemeMode.system, accent, textPrimary, textSecondary, dividerColor),
                        const SizedBox(width: 8),
                        _themeOption('light', TranslationService.tr(language, 'light_theme'), themeMode == ThemeMode.light, accent, textPrimary, textSecondary, dividerColor),
                        const SizedBox(width: 8),
                        _themeOption('dark', TranslationService.tr(language, 'dark_theme'), themeMode == ThemeMode.dark, accent, textPrimary, textSecondary, dividerColor),
                      ],
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: dividerColor),
              // Accent Color
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      TranslationService.tr(language, 'accent_color_section'),
                      style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w600, color: textPrimary),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: AccentTheme.values.map((th) {
                        final isSel = currentAccent == th;
                        return GestureDetector(
                          onTap: () {
                            ref.read(accentThemeProvider.notifier).state = th;
                            if (Hive.isBoxOpen('settings')) {
                              Hive.box('settings').put('accentTheme', th.name);
                            }
                          },
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: th.color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSel ? textPrimary : Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                            child: isSel
                                ? const Icon(Icons.check, color: Colors.white, size: 18)
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: dividerColor),
              // Per 100g vs Per Serving
              SwitchListTile.adaptive(
                secondary: Icon(PhosphorIcons.scales(PhosphorIconsStyle.bold), color: accent, size: 20),
                title: Text(
                  TranslationService.tr(language, 'settings_serving_mode'),
                  style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w600, color: textPrimary),
                ),
                subtitle: Text(
                  _usePerServing
                      ? TranslationService.tr(language, 'settings_per_serving')
                      : TranslationService.tr(language, 'settings_per_100g'),
                  style: GoogleFonts.outfit(fontSize: 12, color: textSecondary),
                ),
                value: _usePerServing,
                activeTrackColor: accent,
                onChanged: (val) {
                  setState(() => _usePerServing = val);
                  if (Hive.isBoxOpen('settings')) {
                    Hive.box('settings').put('usePerServing', val);
                  }
                },
              ),
              Divider(height: 1, color: dividerColor),
              // Funny comments toggle
              SwitchListTile.adaptive(
                secondary: Icon(PhosphorIcons.smiley(PhosphorIconsStyle.bold), color: accent, size: 20),
                title: Text(
                  TranslationService.tr(language, 'settings_funny_roast'),
                  style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w600, color: textPrimary),
                ),
                subtitle: Text(
                  'Include a lighthearted AI roast under product verdict',
                  style: GoogleFonts.outfit(fontSize: 12, color: textSecondary),
                ),
                value: _showFunnyComments,
                activeTrackColor: accent,
                onChanged: (val) {
                  setState(() => _showFunnyComments = val);
                  if (Hive.isBoxOpen('settings')) {
                    Hive.box('settings').put('showFunnyComments', val);
                  }
                },
              ),
              if (_showFunnyComments) ...[
                Divider(height: 1, color: dividerColor),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        TranslationService.tr(language, 'ai_personality'),
                        style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w600, color: textPrimary),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _personaChip('Brutal Honest', aiPersonality, accent, textPrimary, textSecondary, dividerColor),
                          _personaChip('Sarcastic Gen-Z', aiPersonality, accent, textPrimary, textSecondary, dividerColor),
                          _personaChip('Disappointed Trainer', aiPersonality, accent, textPrimary, textSecondary, dividerColor),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),

          const SizedBox(height: 24),

          // ── 3. MORE SECTION ──
          _buildSectionHeader(TranslationService.tr(language, 'settings_more_section'), textSecondary),
          const SizedBox(height: 8),
          _buildCard(
            surfaceColor: surfaceColor,
            dividerColor: dividerColor,
            children: [
              _buildListRow(
                icon: PhosphorIcons.calendar(PhosphorIconsStyle.bold),
                title: TranslationService.tr(language, 'weekly_report'),
                subtitle: 'Your weekly score trends & best finds',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                accent: accent,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WeeklyReportScreen())),
              ),
              Divider(height: 1, color: dividerColor),
              _buildListRow(
                icon: PhosphorIcons.chartBar(PhosphorIconsStyle.bold),
                title: TranslationService.tr(language, 'monthly_report'),
                subtitle: TranslationService.tr(language, 'monthly_report_desc'),
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                accent: accent,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MonthlyReportScreen())),
              ),
              Divider(height: 1, color: dividerColor),
              _buildListRow(
                icon: PhosphorIcons.bookOpen(PhosphorIconsStyle.bold),
                title: TranslationService.tr(language, 'settings_learn'),
                subtitle: 'Additives, processing levels & food safety',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                accent: accent,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LearnScreen())),
              ),
              Divider(height: 1, color: dividerColor),
              _buildListRow(
                icon: PhosphorIcons.chatTeardropDots(PhosphorIconsStyle.bold),
                title: TranslationService.tr(language, 'ai_dietitian'),
                subtitle: 'Ask your personal AI nutritionist questions',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                accent: accent,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DietitianScreen())),
              ),
              Divider(height: 1, color: dividerColor),
              // Avoid list / Blacklist
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(PhosphorIcons.prohibit(PhosphorIconsStyle.bold), color: accent, size: 20),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            TranslationService.tr(language, 'void_list'),
                            style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w600, color: textPrimary),
                          ),
                        ),
                        if (!hasPro)
                          Icon(PhosphorIcons.lockKey(PhosphorIconsStyle.fill), color: AppTheme.scoreBad, size: 16),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      TranslationService.tr(language, 'void_list_desc'),
                      style: GoogleFonts.outfit(fontSize: 12, color: textSecondary),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      enabled: hasPro,
                      controller: TextEditingController(text: blacklist),
                      style: GoogleFonts.outfit(color: textPrimary, fontSize: 13),
                      decoration: InputDecoration(
                        hintText: hasPro ? 'e.g. Red 40, Palm Oil, Aspartame' : 'Unlock Yuck Pro to customize your avoid list',
                        hintStyle: GoogleFonts.outfit(color: textSecondary.withValues(alpha: 0.6), fontSize: 13),
                        filled: true,
                        fillColor: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.02),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: dividerColor)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: dividerColor)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      onChanged: (val) {
                        ref.read(blacklistProvider.notifier).state = val;
                        if (Hive.isBoxOpen('settings')) {
                          Hive.box('settings').put('blacklist', val);
                          Hive.box('settings').put('blacklistTokens', val);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // ── 4. YUCK PRO SECTION ──
          _buildSectionHeader(TranslationService.tr(language, 'settings_pro_section'), textSecondary),
          const SizedBox(height: 8),
          _buildCard(
            surfaceColor: surfaceColor,
            dividerColor: dividerColor,
            children: [
              _buildListRow(
                icon: PhosphorIcons.crown(PhosphorIconsStyle.bold),
                title: hasPro
                    ? TranslationService.tr(language, 'manage_sub')
                    : TranslationService.tr(language, 'upgrade_to_pro'),
                subtitle: hasPro
                    ? TranslationService.tr(language, 'view_change_plan')
                    : TranslationService.tr(language, 'unlock_features'),
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                accent: accent,
                onTap: () {
                  if (hasPro) {
                    RevenueCatUI.presentCustomerCenter();
                  } else {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const PaywallScreen()));
                  }
                },
              ),
              Divider(height: 1, color: dividerColor),
              _buildListRow(
                icon: PhosphorIcons.clockCounterClockwise(PhosphorIconsStyle.bold),
                title: TranslationService.tr(language, 'restore_purchases'),
                subtitle: 'Restore previous subscriptions',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                accent: accent,
                onTap: () async {
                  final info = await RevenueCatService.restorePurchases();
                  final hasActive = ReviewerAccessService.isReviewerAccessActive() ||
                      (info != null && info.entitlements.active.isNotEmpty);
                  if (ReviewerAccessService.isReviewerAccessActive()) {
                    ref.read(userPlanProvider.notifier).state = UserPlan.yearly;
                  } else if (Hive.isBoxOpen('settings')) {
                    final saved = Hive.box('settings').get('userPlan', defaultValue: 'free');
                    ref.read(userPlanProvider.notifier).state = saved == 'yearly'
                        ? UserPlan.yearly
                        : (saved == 'pro' ? UserPlan.pro : UserPlan.free);
                  }
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          hasActive
                              ? TranslationService.tr(language, 'purchases_restored')
                              : TranslationService.tr(language, 'paywall_no_purchases'),
                        ),
                      ),
                    );
                  }
                },
              ),
              Divider(height: 1, color: dividerColor),
              _buildListRow(
                icon: PhosphorIcons.key(PhosphorIconsStyle.bold),
                title: 'Enter access code',
                subtitle: ReviewerAccessService.isReviewerAccessActive()
                    ? 'Reviewer Pro access active'
                    : 'Unlock Pro with an access code',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                accent: accent,
                onTap: () => _showAccessCodeDialog(context, ref),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // ── 5. ABOUT SECTION ──
          _buildSectionHeader(TranslationService.tr(language, 'settings_about_section'), textSecondary),
          const SizedBox(height: 8),
          _buildCard(
            surfaceColor: surfaceColor,
            dividerColor: dividerColor,
            children: [
              _buildListRow(
                icon: PhosphorIcons.chatCircleText(PhosphorIconsStyle.bold),
                title: TranslationService.tr(language, 'settings_feedback_title'),
                subtitle: TranslationService.tr(language, 'settings_feedback_sub'),
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                accent: accent,
                onTap: () => showFeedbackSheet(context),
              ),
              Divider(height: 1, color: dividerColor),
              _buildListRow(
                icon: PhosphorIcons.star(PhosphorIconsStyle.bold),
                title: TranslationService.tr(language, 'settings_rate_title'),
                subtitle: TranslationService.tr(language, 'settings_rate_sub'),
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                accent: accent,
                onTap: FeedbackService.openStoreRating,
              ),
              Divider(height: 1, color: dividerColor),
              _buildListRow(
                icon: PhosphorIcons.info(PhosphorIconsStyle.bold),
                title: 'How Yuck! Scores',
                subtitle: 'Scoring methodology, allergen notice & OpenFoodFacts ODbL',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                accent: accent,
                onTap: () => ScoreInfoSheet.show(
                  context: context,
                  verdict: const ProductVerdict(score: 75, verdict: Verdict.excellent),
                  lang: language,
                  showFullMethodology: true,
                ),
              ),
              Divider(height: 1, color: dividerColor),
              _buildListRow(
                icon: PhosphorIcons.shieldCheck(PhosphorIconsStyle.bold),
                title: TranslationService.tr(language, 'legal_privacy'),
                subtitle: 'Terms of Service & Privacy Policy',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                accent: accent,
                onTap: () => showDialog(context: context, builder: (_) => const PrivacyModal()),
              ),
              Divider(height: 1, color: dividerColor),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Icon(PhosphorIcons.info(PhosphorIconsStyle.bold), color: textSecondary, size: 20),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Version',
                        style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w600, color: textPrimary),
                      ),
                    ),
                    Text(
                      AppInfo.version,
                      style: GoogleFonts.outfit(fontSize: 13, color: textSecondary, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showAccessCodeDialog(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    String? errorText;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Enter access code'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                key: const Key('reviewer_code_input'),
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  hintText: 'XXXX-XXX-XXXX',
                  errorText: errorText,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              key: const Key('reviewer_code_submit'),
              onPressed: () async {
                final ok = await ReviewerAccessService.tryUnlock(controller.text);
                if (ok) {
                  ref.read(userPlanProvider.notifier).state = UserPlan.yearly;
                  if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Pro access unlocked! All features are now active.'),
                      ),
                    );
                  }
                } else {
                  setDialogState(() => errorText = 'Invalid access code');
                }
              },
              child: const Text('Unlock'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  Widget _buildSectionHeader(String title, Color textSecondary) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: GoogleFonts.outfit(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: textSecondary,
        ),
      ),
    );
  }

  Widget _buildCard({
    required Color surfaceColor,
    required Color dividerColor,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _buildListRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color textPrimary,
    required Color textSecondary,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: accent, size: 20),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w600, color: textPrimary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.outfit(fontSize: 12, color: textSecondary),
                  ),
                ],
              ),
            ),
            Icon(PhosphorIcons.caretRight(PhosphorIconsStyle.bold), size: 16, color: textSecondary),
          ],
        ),
      ),
    );
  }

  Widget _themeOption(String key, String label, bool isSelected, Color accent, Color textPrimary, Color textSecondary, Color dividerColor) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          final mode = key == 'light' ? ThemeMode.light : (key == 'dark' ? ThemeMode.dark : ThemeMode.system);
          ref.read(themeModeProvider.notifier).state = mode;
          if (Hive.isBoxOpen('settings')) {
            Hive.box('settings').put('themeMode', key);
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? accent : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: isSelected ? accent : dividerColor),
          ),
          child: Text(
            label,
            style: GoogleFonts.outfit(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? Colors.white : textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _personaChip(String preset, String current, Color accent, Color textPrimary, Color textSecondary, Color dividerColor) {
    final isSelected = current == preset;
    return GestureDetector(
      onTap: () {
        ref.read(aiPersonalityProvider.notifier).state = preset;
        if (Hive.isBoxOpen('settings')) {
          Hive.box('settings').put('aiPersonality', preset);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? accent : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isSelected ? accent : dividerColor),
        ),
        child: Text(
          preset,
          style: GoogleFonts.outfit(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : textSecondary,
          ),
        ),
      ),
    );
  }

  void _showHealthGoalPicker(BuildContext context, HealthProfile current, Color textPrimary, Color textSecondary, Color surfaceColor, Color dividerColor, Color accent) {
    showModalBottomSheet(
      context: context,
      backgroundColor: surfaceColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Select Health Goal', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w800, color: textPrimary)),
                const SizedBox(height: 14),
                ...HealthProfile.values.map((hp) {
                  final isSel = hp == current;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(hp.icon, color: isSel ? accent : textSecondary),
                    title: Text(hp.label, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: isSel ? accent : textPrimary)),
                    subtitle: Text(hp.description, style: GoogleFonts.outfit(fontSize: 12, color: textSecondary)),
                    trailing: isSel ? Icon(Icons.check, color: accent) : null,
                    onTap: () {
                      ref.read(healthProfileProvider.notifier).state = hp;
                      if (Hive.isBoxOpen('settings')) {
                        Hive.box('settings').put('healthProfile', hp.name);
                      }
                      Navigator.pop(context);
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showDietPicker(BuildContext context, String current, Color textPrimary, Color textSecondary, Color surfaceColor, Color dividerColor, Color accent) {
    const diets = ['None', 'Vegan', 'Keto', 'Gluten-Free', 'Vegetarian', 'Clean & Whole Foods'];
    showModalBottomSheet(
      context: context,
      backgroundColor: surfaceColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Dietary Preference', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w800, color: textPrimary)),
                const SizedBox(height: 14),
                ...diets.map((d) {
                  final isSel = d == current;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(d, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: isSel ? accent : textPrimary)),
                    trailing: isSel ? Icon(Icons.check, color: accent) : null,
                    onTap: () {
                      setState(() {});
                      if (Hive.isBoxOpen('settings')) {
                        Hive.box('settings').put('diet', d);
                      }
                      Navigator.pop(context);
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSkinProfilePicker(BuildContext context, SkinProfile current, Color textPrimary, Color textSecondary, Color surfaceColor, Color dividerColor, Color accent) {
    showModalBottomSheet(
      context: context,
      backgroundColor: surfaceColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Skin Type', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w800, color: textPrimary)),
                const SizedBox(height: 14),
                ...SkinProfile.values.map((sp) {
                  final isSel = sp == current;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(sp.icon, color: isSel ? accent : textSecondary),
                    title: Text(sp.label, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: isSel ? accent : textPrimary)),
                    subtitle: Text(sp.description, style: GoogleFonts.outfit(fontSize: 12, color: textSecondary)),
                    trailing: isSel ? Icon(Icons.check, color: accent) : null,
                    onTap: () {
                      ref.read(skinProfileProvider.notifier).state = sp;
                      if (Hive.isBoxOpen('settings')) {
                        Hive.box('settings').put('skinProfile', sp.name);
                      }
                      Navigator.pop(context);
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }
}
