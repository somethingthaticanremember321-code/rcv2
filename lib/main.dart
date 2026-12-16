import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:in_app_update/in_app_update.dart';
import 'providers/theme_provider.dart';
import 'providers/user_provider.dart';
import 'services/translation_service.dart';
import 'theme/app_theme.dart';
import 'screens/home_screen.dart';
import 'screens/scanner_screen.dart';
import 'screens/activity_screen.dart';
import 'screens/dietitian_screen.dart';
import 'screens/settings_screen.dart';

import 'package:flutter_localizations/flutter_localizations.dart';
import 'screens/onboarding_screen.dart';
import 'models/cached_product.dart';
import 'models/product_facts.dart';
import 'models/product_verdict.dart';
import 'services/scoring_service.dart';
import 'services/feedback_service.dart';
import 'screens/product_sheet.dart';
import 'screens/paywall_screen.dart';
import 'services/revenuecat_service.dart';
import 'screens/privacy_modal.dart';
import 'services/analytics_service.dart';
import 'services/offline_db_service.dart';
import 'services/notification_service.dart';
import 'services/gamification_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'firebase_options.dart';
import 'services/ai_gateway.dart';
import 'services/ai_service.dart';
import 'services/usage_service.dart';
import 'services/ads_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  Hive.registerAdapter(CachedProductAdapter());
  await Hive.openBox('scan_history');
  await Hive.openBox('settings');
  await Hive.openBox('barcode_db');

  // ── Grandfathering Protocol (ASO Protection) ──
  final settingsBox = Hive.box('settings');
  final historyBox = Hive.box('scan_history');
  if (!settingsBox.containsKey('isLegacyFree')) {
    if (historyBox.length >= 5) {
      settingsBox.put('isLegacyFree', true);
    } else {
      settingsBox.put('isLegacyFree', false);
    }
  }

  await UsageService.init();

  // Initialize Firebase & local SDK configs only before runApp so cold start never stalls
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize Supabase local client synchronously (network anonymous session runs after frame 1)
  await Supabase.initialize(
    url: 'https://ltxehjhxigulawmknxrx.supabase.co',
    publishableKey: 'sb_publishable_hWiQx-5Ux1JA_CssBi_qbw_RbtentwU',
  );

  try {
    await AIService.initializeModel();
  } catch (e) {
    debugPrint("AI Service initialization failed: $e");
  }

  // Initialize PostHog with strict privacy masking enabled before PostHogWidget mounts
  try {
    final posthogConfig = PostHogConfig('phc_CfnjTMP3ZUUP4gBjC6o7LgULB5AbssASQYxNDEHtnm82');
    posthogConfig.host = 'https://us.i.posthog.com';
    posthogConfig.sessionReplay = true;
    posthogConfig.captureApplicationLifecycleEvents = true;
    posthogConfig.sessionReplayConfig.maskAllTexts = true;
    posthogConfig.sessionReplayConfig.maskAllImages = true;
    await Posthog().setup(posthogConfig);
  } catch (e) {
    debugPrint("PostHog initialization failed: $e");
  }

  // Configure Crashlytics with resilient error filters
  bool isIgnorableNonFatalError(String str) {
    final lower = str.toLowerCase();
    return lower.contains('fonts.gstatic.com') ||
        lower.contains('failed to load font') ||
        lower.contains('handshakeexception') ||
        lower.contains('permissionrequestinprogress') ||
        lower.contains('another permission request is already in progress') ||
        lower.contains('controllerinitializing') ||
        lower.contains('controlleruninitialized') ||
        lower.contains('the mobilescannercontroller is still initializing') ||
        lower.contains('the mobilescannercontroller has not been initialized');
  }

  FlutterError.onError = (errorDetails) {
    final str = errorDetails.exceptionAsString();
    if (isIgnorableNonFatalError(str)) {
      debugPrint('Silenced non-fatal framework error: $str');
      return;
    }
    FirebaseCrashlytics.instance.recordFlutterError(errorDetails);
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    final str = error.toString();
    if (isIgnorableNonFatalError(str)) {
      debugPrint('Silenced non-fatal platform error: $str');
      return true;
    }
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };

  final container = ProviderContainer();
  RevenueCatService.setOnPlanSynced((plan) {
    container.read(userPlanProvider.notifier).state = plan;
  });

  runApp(UncontrolledProviderScope(container: container, child: const MyApp()));

  // Run all network-bound SDK initialization cleanly after the first frame renders.
  unawaited(_bootstrapNetworkServices(settingsBox));
}

Future<void> _bootstrapNetworkServices(Box settingsBox) async {
  try {
    await RevenueCatService.initialize();
  } catch (e) {
    debugPrint('RevenueCat init error: $e');
  }

  try {
    final supabaseUid = await AiGateway.ensureAnonymousSession();
    await RevenueCatService.syncUserIdentity(supabaseUid);
  } catch (e) {
    debugPrint('Supabase/RevenueCat identity sync error: $e');
  }

  try {
    final savedPlan = settingsBox.get('userPlan', defaultValue: 'free');
    final isPro = savedPlan == 'pro' || savedPlan == 'yearly';
    await AdsService.initialize(
      shouldPreload: !isPro && UsageService.canWatchAdForScan(),
    );
  } catch (e) {
    debugPrint('AdsService init error: $e');
  }

  try {
    final remoteConfig = FirebaseRemoteConfig.instance;
    await remoteConfig.setConfigSettings(RemoteConfigSettings(
      fetchTimeout: const Duration(seconds: 10),
      minimumFetchInterval: const Duration(hours: 1),
    ));
    await remoteConfig.setDefaults(const {
      "paywall_price_text": "20 QAR Lifetime",
      "paywall_subtitle": "Unlock unlimited scans forever. No subscriptions.",
    });
    await remoteConfig.fetchAndActivate();
  } catch (e) {
    debugPrint("Remote config failed to init: $e");
  }
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent = ref.watch(accentThemeProvider);
    final themeMode = ref.watch(themeModeProvider);
    final lang = ref.watch(languageProvider);

    final isFirstLaunch =
        Hive.box('settings').get('isFirstLaunch', defaultValue: true);

    return MaterialApp(
      title: 'Yuck',
      locale: Locale(lang),
      supportedLocales: const [
        Locale('en'),
        Locale('es'),
        Locale('ar'),
        Locale('tr')
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate
      ],
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(accent.color),
      darkTheme: AppTheme.darkTheme(accent.color),
      themeMode: themeMode,
      navigatorObservers: [
        PosthogObserver(),
      ],
      builder: (context, child) => PostHogWidget(
        child: child ?? const SizedBox.shrink(),
      ),
      home: isFirstLaunch ? const OnboardingScreen() : const AppShell(),
    );
  }
}

class AppShell extends ConsumerStatefulWidget {
  final int initialIndex;
  final bool openSampleOnLaunch;

  const AppShell({
    super.key,
    this.initialIndex = 0,
    this.openSampleOnLaunch = false,
  });

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  late int _currentIndex;

  final List<String> _screenNames = [
    'Home',
    'Activity',
    'Scan',
    'Dietitian',
    'Settings',
  ];


  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, _screenNames.length - 1);
    AnalyticsService.logScreenView(_screenNames[_currentIndex]);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkPrivacy();
      _initOfflineDB();
      if (widget.openSampleOnLaunch) {
        unawaited(_presentSampleProductSheet());
      }
      // Defer notification init & timezone DB load briefly so frame 1 and
      // camera permission prompts never contend or trigger ANRs.
      Future<void>.delayed(const Duration(seconds: 3), () async {
        try {
          await NotificationService.scheduleAllReminders(
            currentStreak: GamificationService.dailyStreak,
          );
          await NotificationService.scheduleMonthlyReport();
        } catch (e) {
          debugPrint('Notification scheduling caught error: $e');
        }
      });
      // Check for a Play Store update silently in the background.
      _checkForUpdate();
    });
  }

  Future<void> _presentSampleProductSheet() async {
    if (!mounted) return;
    const sampleFacts = ProductFacts(
      name: 'Nacho Cheese Tortilla Chips',
      brand: 'Conventional Snack Co.',
      barcode: '0028400090896',
      category: ProductCategory.food,
      servingSizeG: 28,
      novaGroup: 4,
      ingredientsText:
          'Corn, Vegetable Oil (Corn, Canola, and/or Sunflower Oil), Maltodextrin, Salt, Cheddar Cheese, Monosodium Glutamate, Red 40, Yellow 5, Yellow 6.',
      nutrition: NutritionPer100(
        kcal: 500,
        carbsG: 61,
        sugarG: 3.5,
        fatG: 25,
        satFatG: 3.6,
        saltG: 1.8,
        fiberG: 3.6,
        proteinG: 7.1,
      ),
      additives: [
        AdditiveFact(code: 'E129', name: 'Red 40 (Allura Red)', risk: RiskLevel.high),
        AdditiveFact(code: 'E110', name: 'Yellow 6 (Sunset Yellow)', risk: RiskLevel.high),
        AdditiveFact(code: 'E621', name: 'Monosodium Glutamate', risk: RiskLevel.moderate),
      ],
      sources: {'demo': FactSource.database},
    );
    final verdict = ScoringService.scoreFood(sampleFacts);
    final lang = ref.read(languageProvider);
    final translated = TranslationService.tr(lang, 'ob_sample_overview');
    final sampleVerdict = ProductVerdict(
      score: verdict.score,
      verdict: verdict.verdict,
      negatives: verdict.negatives,
      positives: verdict.positives,
      overview: translated == 'ob_sample_overview'
          ? 'Sample scan: ultra-processed snack with synthetic dyes (Red 40, Yellow 6), refined seed oils, and 1.8 g salt per 100 g.'
          : translated,
      alternatives: verdict.alternatives,
      hasEstimates: false,
      cappedBy: verdict.cappedBy,
      servingSizeText: '28 g',
      isCosmetic: false,
      breakdown: verdict.breakdown,
      keyTakeaways: verdict.keyTakeaways,
    );

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProductSheet(
          facts: sampleFacts,
          verdict: sampleVerdict,
          avoidListWarning: 'Red 40',
          isModal: false,
        ),
      ),
    );
    if (!mounted) return;
    final isPro = ref.read(userPlanProvider) != UserPlan.free;
    if (FeedbackService.shouldShowPostFirstScanPaywall(isPro: isPro)) {
      await FeedbackService.markPostFirstScanPaywallShown();
      if (mounted) {
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PaywallScreen(isOnboarding: false)),
        );
      }
    }
    if (mounted) {
      setState(() => _currentIndex = 2);
    }
  }

  /// Checks Google Play for a pending update and downloads it flexibly
  /// (background download while the user keeps using the app).
  Future<void> _checkForUpdate() async {
    try {
      final info = await InAppUpdate.checkForUpdate();
      if (info.updateAvailability == UpdateAvailability.updateAvailable) {
        if (info.flexibleUpdateAllowed) {
          await InAppUpdate.startFlexibleUpdate();
          // Listen for download completion, then nudge the user.
          InAppUpdate.installUpdateListener.listen((status) {
            if (status == InstallStatus.downloaded && mounted) {
              _showUpdateSnackBar();
            }
          });
        } else if (info.immediateUpdateAllowed) {
          await InAppUpdate.performImmediateUpdate();
        }
      }
    } catch (e) {
      // Silent — update check failures should never crash the app.
      debugPrint('In-app update check failed: $e');
    }
  }

  void _showUpdateSnackBar() {
    if (!mounted) return;
    final accent = ref.read(accentThemeProvider).color;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          '✅ Update downloaded — tap to apply',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        action: SnackBarAction(
          label: 'Restart',
          textColor: accent,
          onPressed: () async {
            try {
              await InAppUpdate.completeFlexibleUpdate();
            } catch (_) {}
          },
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.only(bottom: 24, left: 24, right: 24),
      ),
    );
  }

  Future<void> _initOfflineDB() async {
    if (OfflineDBService.isReady) {
      if (mounted) {
        ref.read(dbProgressProvider.notifier).state = const DbProgressState(isReady: true, progress: 1.0);
      }
      return;
    }

    try {
      await OfflineDBService.initialize(
        onProgress: (progress, message) {
          if (mounted) {
            ref.read(dbProgressProvider.notifier).state = DbProgressState(
              isReady: progress >= 1.0,
              progress: progress,
              message: message,
            );
          }
        },
      );
    } catch (e) {
      debugPrint("DB Init error: $e");
    } finally {
      if (mounted) {
        ref.read(dbProgressProvider.notifier).state = const DbProgressState(isReady: true, progress: 1.0);
      }
    }
  }

  void _checkPrivacy() {
    final box = Hive.box('settings');
    final isAccepted = box.get('privacyAccepted', defaultValue: false);
    if (!isAccepted) {
      showDialog(
        context: context,
        barrierDismissible: false, // Mandatory
        builder: (context) => const PopScope(
          canPop: false, // Prevent back button
          child: PrivacyModal(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = ref.watch(accentThemeProvider).color;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lang = ref.watch(languageProvider);

    final screens = [
      HomeScreen(
        onSelectTab: (idx) => setState(() => _currentIndex = idx),
        onOpenScanner: () => setState(() => _currentIndex = 2),
      ),
      ActivityScreen(
        onNavigateScan: () => setState(() => _currentIndex = 2),
      ),
      ScannerScreen(
        isStandalone: false,
        isActive: _currentIndex == 2,
      ),
      const DietitianScreen(),
      const SettingsScreen(),
    ];

    return Stack(
      children: [
        Scaffold(
          extendBody: true,
          body: IndexedStack(
            index: _currentIndex,
            children: screens,
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E22) : Colors.white,
              border: Border(
                top: BorderSide(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : const Color(0xFFE4E1D8),
                  width: 1,
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 64,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildNavItem(0, PhosphorIcons.house(PhosphorIconsStyle.fill), TranslationService.tr(lang, 'nav_home'), accent, isDark),
                    _buildNavItem(1, PhosphorIcons.clockCounterClockwise(PhosphorIconsStyle.bold), TranslationService.tr(lang, 'nav_activity'), accent, isDark),
                    _buildScanNavItem(2, PhosphorIcons.barcode(PhosphorIconsStyle.bold), TranslationService.tr(lang, 'nav_scan'), accent, isDark),
                    _buildNavItem(3, PhosphorIcons.chatTeardropDots(PhosphorIconsStyle.fill), TranslationService.tr(lang, 'nav_dietitian'), accent, isDark),
                    _buildNavItem(4, PhosphorIcons.gearSix(PhosphorIconsStyle.fill), TranslationService.tr(lang, 'nav_settings'), accent, isDark),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label, Color accent, bool isDark) {
    final isSelected = _currentIndex == index;
    final unselectedColor =
        isDark ? Colors.white.withValues(alpha: 0.45) : const Color(0xFF71717A);
    final color = isSelected ? accent : unselectedColor;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          setState(() => _currentIndex = index);
          AnalyticsService.logScreenView(_screenNames[_currentIndex]);
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 36,
              child: Center(
                child: Icon(icon, color: color, size: 22),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                color: color,
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScanNavItem(int index, IconData icon, String label, Color accent, bool isDark) {
    final isSelected = _currentIndex == index;
    final unselectedTextColor =
        isDark ? Colors.white.withValues(alpha: 0.45) : const Color(0xFF71717A);
    final textColor = isSelected ? accent : unselectedTextColor;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          setState(() => _currentIndex = index);
          AnalyticsService.logScreenView(_screenNames[_currentIndex]);
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: accent,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                color: textColor,
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


