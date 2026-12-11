import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../main.dart';
import '../providers/user_provider.dart';
import '../services/analytics_service.dart';
import '../services/revenuecat_service.dart';
import '../services/translation_service.dart';
import '../services/usage_service.dart';
import '../theme/app_theme.dart';
import 'privacy_modal.dart';

class PaywallScreen extends ConsumerStatefulWidget {
  final bool isOnboarding;
  final Offering? offeringOverride;
  final bool? adsSupportedOverride;

  const PaywallScreen({
    super.key,
    this.isOnboarding = false,
    this.offeringOverride,
    this.adsSupportedOverride,
  });

  @visibleForTesting
  static int? extractFreeTrialDays(StoreProduct product) {
    final intro = product.introductoryPrice;
    if (intro != null &&
        intro.price == 0.0 &&
        intro.periodNumberOfUnits > 0 &&
        intro.cycles > 0) {
      final totalUnits = intro.periodNumberOfUnits * intro.cycles;
      switch (intro.periodUnit) {
        case PeriodUnit.day:
          return totalUnits;
        case PeriodUnit.week:
          return totalUnits * 7;
        case PeriodUnit.month:
        case PeriodUnit.year:
        case PeriodUnit.unknown:
          break;
      }
    }

    // Google Play Billing v5+ subscriptions populate defaultOption.freePhase
    // or one of subscriptionOptions[*].freePhase even when introductoryPrice is null.
    final candidates = <SubscriptionOption?>[
      product.defaultOption,
      ...?product.subscriptionOptions,
    ];
    for (final option in candidates) {
      final freePhase = option?.freePhase;
      final freePeriod = freePhase?.billingPeriod;
      if (freePeriod != null && freePeriod.value > 0) {
        final cycles = (freePhase?.billingCycleCount ?? 1) > 0
            ? (freePhase?.billingCycleCount ?? 1)
            : 1;
        final totalUnits = freePeriod.value * cycles;
        switch (freePeriod.unit) {
          case PeriodUnit.day:
            return totalUnits;
          case PeriodUnit.week:
            return totalUnits * 7;
          case PeriodUnit.month:
          case PeriodUnit.year:
          case PeriodUnit.unknown:
            continue;
        }
      }
    }

    return null;
  }

  static ({String prefix, String suffix, bool commaDecimal}) _extractPriceAffixes(
    StoreProduct product,
  ) {
    final priceStr = product.priceString.trim();
    final match = RegExp(r'\d[\d.,\s\u00A0]*\d|\d').firstMatch(priceStr);
    if (match == null) {
      final code = product.currencyCode.trim();
      return (
        prefix: code.isNotEmpty ? '$code ' : '',
        suffix: '',
        commaDecimal: false,
      );
    }
    final prefix = priceStr.substring(0, match.start);
    final suffix = priceStr.substring(match.end);
    final numPart = match.group(0)!;
    final commaDecimal = RegExp(r',\d{1,2}$').hasMatch(numPart);
    if (prefix.isEmpty &&
        suffix.isEmpty &&
        product.currencyCode.trim().isNotEmpty) {
      return (
        prefix: '${product.currencyCode.trim()} ',
        suffix: '',
        commaDecimal: commaDecimal,
      );
    }
    return (prefix: prefix, suffix: suffix, commaDecimal: commaDecimal);
  }

  @visibleForTesting
  static String formatPerMonthPrice(StoreProduct annualProduct) {
    final perMonth = annualProduct.price > 0 ? annualProduct.price / 12 : 0.0;
    final affixes = _extractPriceAffixes(annualProduct);
    var amount = perMonth.toStringAsFixed(2);
    if (affixes.commaDecimal) {
      amount = amount.replaceFirst('.', ',');
    }
    return '${affixes.prefix}$amount${affixes.suffix}';
  }

  static String _formatZeroAmount(StoreProduct product) {
    final affixes = _extractPriceAffixes(product);
    return '${affixes.prefix}0${affixes.suffix}';
  }

  @visibleForTesting
  static int? computeAnnualSavingsPct(
    StoreProduct? monthly,
    StoreProduct? annual,
  ) {
    if (monthly == null || annual == null) return null;
    if (monthly.price <= 0 || annual.price <= 0) return null;
    final yearlyAtMonthly = monthly.price * 12;
    final rawPct = ((yearlyAtMonthly - annual.price) / yearlyAtMonthly) * 100;
    if (rawPct < 5.0) return null;
    return rawPct.round().clamp(1, 95);
  }

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen> {
  Offering? _offering;
  Package? _selectedPackage;
  bool _isLoading = true;
  bool _isPurchasing = false;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    if (widget.offeringOverride != null) {
      final offering = widget.offeringOverride!;
      final hasAnyPackage = offering.monthly != null ||
          offering.annual != null ||
          offering.lifetime != null;
      _offering = offering;
      _selectedPackage =
          offering.annual ?? offering.monthly ?? offering.lifetime;
      _isLoading = false;
      _loadFailed = !hasAnyPackage;
    } else {
      _loadOfferings();
    }
    AnalyticsService.logScreenView('Paywall');
    AnalyticsService.logPaywallShown();
  }

  Future<void> _loadOfferings() async {
    setState(() {
      _isLoading = true;
      _loadFailed = false;
    });
    try {
      final offering = await RevenueCatService.fetchCurrentOffering();
      if (!mounted) return;
      final hasAnyPackage = offering != null &&
          (offering.monthly != null ||
              offering.annual != null ||
              offering.lifetime != null);
      setState(() {
        _offering = offering;
        _selectedPackage =
            offering?.annual ?? offering?.monthly ?? offering?.lifetime;
        _isLoading = false;
        _loadFailed = !hasAnyPackage;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadFailed = true;
      });
    }
  }

  Future<void> _purchase(Package pkg) async {
    if (_isPurchasing) return;
    setState(() => _isPurchasing = true);
    AnalyticsService.logPurchaseClick(pkg.identifier);
    try {
      final customerInfo = await RevenueCatService.purchasePackage(pkg);
      if (!mounted) return;

      if (customerInfo != null && customerInfo.entitlements.active.isNotEmpty) {
        ref.read(userPlanProvider.notifier).state = _readPlanFromHive();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Subscribed to ${pkg.storeProduct.title}!'),
            backgroundColor: AppTheme.primaryGreen,
          ),
        );
        if (widget.isOnboarding) {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AppShell()));
        } else {
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Purchase could not be completed. Please try again.'),
          backgroundColor: AppTheme.coralAction,
        ),
      );
    } finally {
      if (mounted) setState(() => _isPurchasing = false);
    }
  }

  UserPlan _readPlanFromHive() {
    if (!Hive.isBoxOpen('settings')) return UserPlan.free;
    final box = Hive.box('settings');
    final saved = box.get('userPlan', defaultValue: 'free');
    if (saved == 'yearly') return UserPlan.yearly;
    if (saved == 'pro') return UserPlan.pro;
    return UserPlan.free;
  }

  Future<void> _restore() async {
    if (_isPurchasing) return;
    setState(() => _isPurchasing = true);
    final lang = ref.read(languageProvider);
    try {
      final info = await RevenueCatService.restorePurchases();
      if (!mounted) return;
      final hasActive = info != null && info.entitlements.active.isNotEmpty;
      ref.read(userPlanProvider.notifier).state = _readPlanFromHive();

      if (hasActive) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(TranslationService.tr(lang, 'purchases_restored')),
            backgroundColor: AppTheme.primaryGreen,
          ),
        );
        if (widget.isOnboarding) {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AppShell()));
        } else {
          Navigator.pop(context);
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(TranslationService.tr(lang, 'paywall_no_purchases')),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(TranslationService.tr(lang, 'paywall_restore_error'))),
      );
    } finally {
      if (mounted) setState(() => _isPurchasing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = ref.watch(userPlanProvider);
    final lang = ref.watch(languageProvider);

    return Directionality(
      textDirection: TranslationService.isRtl(lang) ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
      backgroundColor: AppTheme.darkGreyBackground,
      appBar: AppBar(
        title: Text(
          TranslationService.tr(lang, 'paywall_title'),
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
        leading: widget.isOnboarding
            ? null
            : IconButton(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(Icons.close_rounded, color: Colors.white70),
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: () => Navigator.pop(context),
              ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: _isPurchasing ? null : _restore,
            child: Text(
              TranslationService.tr(lang, 'paywall_restore_btn'),
              style: GoogleFonts.outfit(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryGreen),
            )
          : _buildOfferingsBody(plan, lang),
      ),
    );
  }

  Widget _buildOfferingsBody(UserPlan currentPlan, String lang) {
    final offering = _offering;
    final monthly = offering?.monthly;
    final annual = offering?.annual;
    final lifetime = offering?.lifetime;
    final hasPackages = monthly != null || annual != null || lifetime != null;
    final adsSupported =
        widget.adsSupportedOverride ?? UsageService.adsSupportedOnPlatform;
    final selectedPkg = _selectedPackage ?? annual ?? monthly ?? lifetime;
    final selectedTrialDays = selectedPkg != null
        ? PaywallScreen.extractFreeTrialDays(selectedPkg.storeProduct)
        : null;

    final savingsPct = annual != null
        ? PaywallScreen.computeAnnualSavingsPct(
            monthly?.storeProduct,
            annual.storeProduct,
          )
        : null;
    final annualBadge = savingsPct != null
        ? TranslationService.tr(lang, 'paywall_save_pct')
            .replaceAll('{pct}', '$savingsPct')
        : TranslationService.tr(lang, 'paywall_best_value_badge');
    final annualTrialDays = annual != null
        ? PaywallScreen.extractFreeTrialDays(annual.storeProduct)
        : null;
    final annualTrialBadge = annualTrialDays != null
        ? TranslationService.tr(lang, 'paywall_trial_badge')
            .replaceAll('{n}', '$annualTrialDays')
        : null;
    final annualPerMonth = annual != null
        ? TranslationService.tr(lang, 'paywall_per_month_anchor').replaceAll(
            '{price}',
            PaywallScreen.formatPerMonthPrice(annual.storeProduct),
          )
        : null;

    return Stack(
      children: [
        CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        TranslationService.tr(lang, 'paywall_heading'),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        TranslationService.tr(lang, 'paywall_subheading'),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(color: Colors.white70, fontSize: 15, height: 1.4),
                      ),
                      const SizedBox(height: 24),

                      if (hasPackages && !_loadFailed) ...[
                        if (annual != null) ...[
                          _buildPackageCard(
                            key: const Key('paywall_pkg_annual'),
                            package: annual,
                            label: TranslationService.tr(lang, 'paywall_pkg_yearly'),
                            icon: Icons.star_rounded,
                            color: AppTheme.primaryGreen,
                            isActive: currentPlan == UserPlan.yearly,
                            isSelected: selectedPkg?.identifier == annual.identifier,
                            badge: annualBadge,
                            trialBadge: annualTrialBadge,
                            subPriceLine: annualPerMonth,
                            lang: lang,
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (monthly != null) ...[
                          _buildPackageCard(
                            key: const Key('paywall_pkg_monthly'),
                            package: monthly,
                            label: TranslationService.tr(lang, 'paywall_pkg_monthly'),
                            icon: Icons.calendar_month_rounded,
                            color: const Color(0xFF38BDF8),
                            isActive: currentPlan == UserPlan.pro,
                            isSelected: selectedPkg?.identifier == monthly.identifier,
                            trialBadge: _trialBadgeFor(monthly, lang),
                            lang: lang,
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (lifetime != null)
                          _buildPackageCard(
                            key: const Key('paywall_pkg_lifetime'),
                            package: lifetime,
                            label: TranslationService.tr(lang, 'paywall_pkg_lifetime'),
                            icon: Icons.all_inclusive_rounded,
                            color: Colors.white70,
                            isActive: currentPlan == UserPlan.yearly,
                            isSelected: selectedPkg?.identifier == lifetime.identifier,
                            trialBadge: _trialBadgeFor(lifetime, lang),
                            lang: lang,
                          ),
                        if (selectedPkg != null && selectedTrialDays != null) ...[
                          const SizedBox(height: 18),
                          _buildTrialTimeline(
                            selectedPkg,
                            selectedTrialDays,
                            lang,
                          ),
                        ],
                        if (selectedPkg != null) ...[
                          const SizedBox(height: 18),
                          _buildPrimaryCta(
                            selectedPkg,
                            selectedTrialDays,
                            currentPlan,
                            lang,
                          ),
                        ],
                      ] else ...[
                        _buildStoreUnavailableCard(lang),
                      ],

                      const SizedBox(height: 16),
                      _buildTrustStrip(lang),
                      const SizedBox(height: 24),

                      if (adsSupported)
                        _buildFeatureRow(Icons.block_rounded, TranslationService.tr(lang, 'paywall_feat_noads')),
                      _buildFeatureRow(Icons.all_inclusive_rounded, TranslationService.tr(lang, 'paywall_feat_unlimited')),
                      _buildFeatureRow(PhosphorIconsBold.arrowsLeftRight, TranslationService.tr(lang, 'paywall_feat_swaps')),
                      _buildFeatureRow(Icons.psychology_rounded, TranslationService.tr(lang, 'paywall_feat_ai')),
                      _buildFeatureRow(Icons.history_rounded, TranslationService.tr(lang, 'paywall_feat_history')),
                      _buildFeatureRow(Icons.shield_rounded, TranslationService.tr(lang, 'paywall_feat_shield')),

                      if (widget.isOnboarding) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 48,
                          child: TextButton(
                            key: const Key('paywall_skip_free_btn'),
                            onPressed: _isPurchasing
                                ? null
                                : () {
                                    Navigator.pushReplacement(
                                      context,
                                      MaterialPageRoute(builder: (_) => const AppShell()),
                                    );
                                  },
                            style: TextButton.styleFrom(foregroundColor: Colors.white70),
                            child: Text(
                              TranslationService.tr(lang, 'paywall_skip_free'),
                              style: GoogleFonts.outfit(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                decoration: TextDecoration.underline,
                                decorationColor: Colors.white38,
                              ),
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 20),
                      _buildLegalComplianceFooter(context, lang),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),

        if (_isPurchasing)
          Container(
            color: Colors.black.withValues(alpha: 0.7),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(color: AppTheme.primaryGreen),
                  const SizedBox(height: 16),
                  Text(
                    TranslationService.tr(lang, 'paywall_processing'),
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String? _trialBadgeFor(Package pkg, String lang) {
    final days = PaywallScreen.extractFreeTrialDays(pkg.storeProduct);
    if (days == null) return null;
    return TranslationService.tr(lang, 'paywall_trial_badge')
        .replaceAll('{n}', '$days');
  }

  Widget _buildTrialTimeline(
    Package selectedPkg,
    int trialDays,
    String lang,
  ) {
    final dueToday = PaywallScreen._formatZeroAmount(selectedPkg.storeProduct);
    final renewPrice = selectedPkg.storeProduct.priceString;

    final steps = [
      (
        icon: PhosphorIconsBold.lockOpen,
        color: AppTheme.primaryGreen,
        title: TranslationService.tr(lang, 'paywall_trial_step1_title'),
        desc: TranslationService.tr(lang, 'paywall_trial_step1_desc')
            .replaceAll('{due}', dueToday),
      ),
      (
        icon: PhosphorIconsBold.bellSimpleRinging,
        color: const Color(0xFF38BDF8),
        title: TranslationService.tr(lang, 'paywall_trial_step2_title'),
        desc: TranslationService.tr(lang, 'paywall_trial_step2_desc'),
      ),
      (
        icon: PhosphorIconsBold.crownSimple,
        color: const Color(0xFFF59E0B),
        title: TranslationService.tr(lang, 'paywall_trial_step3_title')
            .replaceAll('{n}', '$trialDays'),
        desc: TranslationService.tr(lang, 'paywall_trial_step3_desc')
            .replaceAll('{price}', renewPrice),
      ),
    ];

    return Container(
      key: const Key('paywall_trial_timeline'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF242428),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.primaryGreen.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            TranslationService.tr(lang, 'paywall_trial_title'),
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          for (int i = 0; i < steps.length; i++) ...[
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: steps[i].color.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: steps[i].color.withValues(alpha: 0.6),
                          ),
                        ),
                        child: Icon(
                          steps[i].icon,
                          color: steps[i].color,
                          size: 17,
                        ),
                      ),
                      if (i < steps.length - 1)
                        Expanded(
                          child: Container(
                            width: 2,
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            color: Colors.white.withValues(alpha: 0.14),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        bottom: i < steps.length - 1 ? 14 : 0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            steps[i].title,
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            steps[i].desc,
                            style: GoogleFonts.outfit(
                              color: Colors.white70,
                              fontSize: 12.5,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPrimaryCta(
    Package selectedPkg,
    int? trialDays,
    UserPlan currentPlan,
    String lang,
  ) {
    final isSelectedActive =
        (selectedPkg.packageType == PackageType.monthly &&
                currentPlan == UserPlan.pro) ||
            ((selectedPkg.packageType == PackageType.annual ||
                    selectedPkg.packageType == PackageType.lifetime) &&
                currentPlan == UserPlan.yearly);
    final label = isSelectedActive
        ? TranslationService.tr(lang, 'paywall_active_badge')
        : (trialDays != null
            ? TranslationService.tr(lang, 'out_of_scans_ios_btn')
            : TranslationService.tr(lang, 'btn_get_pro'));

    return SizedBox(
      height: 54,
      child: ElevatedButton(
        key: const Key('paywall_primary_cta'),
        onPressed: (isSelectedActive || _isPurchasing)
            ? null
            : () => _purchase(selectedPkg),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryGreen,
          foregroundColor: const Color(0xFF09090B),
          disabledBackgroundColor: Colors.white12,
          disabledForegroundColor: Colors.white54,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _buildTrustStrip(String lang) {
    final items = [
      (
        icon: PhosphorIconsBold.xCircle,
        label: TranslationService.tr(lang, 'paywall_trust_cancel'),
      ),
      (
        icon: PhosphorIconsBold.shieldCheck,
        label: TranslationService.tr(lang, 'paywall_trust_private'),
      ),
      (
        icon: PhosphorIconsBold.arrowCounterClockwise,
        label: TranslationService.tr(lang, 'paywall_trust_restore'),
      ),
    ];

    return Container(
      key: const Key('paywall_trust_strip'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    items[i].icon,
                    size: 14,
                    color: AppTheme.primaryGreen,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      items[i].label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        color: Colors.white70,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (i < items.length - 1)
              Container(
                width: 1,
                height: 16,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                color: Colors.white.withValues(alpha: 0.12),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildStoreUnavailableCard(String lang) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF242428),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.cloud_off_rounded, color: Color(0xFFF59E0B), size: 36),
          const SizedBox(height: 12),
          Text(
            TranslationService.tr(lang, 'paywall_unavailable_title'),
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            TranslationService.tr(lang, 'paywall_unavailable_desc'),
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              color: Colors.white70,
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _loadOfferings,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(
                TranslationService.tr(lang, 'retry'),
                style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF157A44),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 48,
            child: OutlinedButton(
              onPressed: _isPurchasing ? null : _restore,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(color: Colors.white.withValues(alpha: 0.28)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(
                TranslationService.tr(lang, 'paywall_restore_btn'),
                style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPackageCard({
    Key? key,
    required Package package,
    required String label,
    required IconData icon,
    required Color color,
    required bool isActive,
    required bool isSelected,
    required String lang,
    String? badge,
    String? trialBadge,
    String? subPriceLine,
  }) {
    final String displayPrice = package.storeProduct.priceString;

    final highlighted = isActive || isSelected;
    final VoidCallback? action = (isActive || _isPurchasing)
        ? null
        : () => setState(() => _selectedPackage = package);

    return Material(
      key: key,
      color: highlighted ? color.withValues(alpha: 0.14) : const Color(0xFF242428),
      borderRadius: BorderRadius.circular(24.0),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: action,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24.0),
            border: Border.all(
              color: highlighted ? color : Colors.white.withValues(alpha: 0.14),
              width: highlighted ? 2.0 : 1.0,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Text(
                          label,
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (badge != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              badge,
                              style: GoogleFonts.outfit(
                                color: const Color(0xFF09090B),
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        if (trialBadge != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFF157A44),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              trialBadge,
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      displayPrice,
                      style: GoogleFonts.outfit(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subPriceLine != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subPriceLine,
                        style: GoogleFonts.outfit(
                          color: color,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (isActive)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: color),
                  ),
                  child: Text(
                    TranslationService.tr(lang, 'paywall_active_badge'),
                    style: GoogleFonts.outfit(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                )
              else if (isSelected)
                Icon(
                  PhosphorIconsBold.checkCircle,
                  color: color,
                  size: 22,
                )
              else
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                      width: 1.5,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primaryGreen, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.82),
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openLegalUrl(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (launched) return;
    } catch (_) {}
    if (!context.mounted) return;
    await showDialog(context: context, builder: (_) => const PrivacyModal());
  }

  Widget _buildLegalComplianceFooter(BuildContext context, String lang) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Column(
        children: [
          Text(
            TranslationService.tr(lang, 'paywall_legal_autorenew'),
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              color: Colors.white60,
              fontSize: 11.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: Colors.white,
                ),
                onPressed: () => _openLegalUrl(context, 'https://yuck-5e75e.web.app/terms'),
                child: Text(
                  TranslationService.tr(lang, 'paywall_legal_terms'),
                  style: GoogleFonts.outfit(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.underline,
                    decorationColor: Colors.white54,
                  ),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: Colors.white,
                ),
                onPressed: () => _openLegalUrl(context, 'https://yuck-5e75e.web.app/privacy'),
                child: Text(
                  TranslationService.tr(lang, 'paywall_legal_privacy'),
                  style: GoogleFonts.outfit(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.underline,
                    decorationColor: Colors.white54,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
