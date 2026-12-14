import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:yuck/providers/user_provider.dart';
import 'package:yuck/screens/paywall_screen.dart';
import 'package:yuck/services/revenuecat_service.dart';

Offering _buildTestOffering({
  bool withTrial = true,
  double monthlyPrice = 59.99,
  String monthlyPriceStr = '₺59.99',
  double annualPrice = 359.88,
  String annualPriceStr = '₺359.88',
  String currencyCode = 'TRY',
}) {
  const ctx = PresentedOfferingContext('default', null, null);
  final monthly = Package(
    r'$rc_monthly',
    PackageType.monthly,
    StoreProduct(
      'yuck_pro_monthly',
      'Monthly Pro',
      'Yuck Pro Monthly',
      monthlyPrice,
      monthlyPriceStr,
      currencyCode,
    ),
    ctx,
  );
  final annual = Package(
    r'$rc_annual',
    PackageType.annual,
    StoreProduct(
      'yuck_pro_yearly',
      'Annual Pro',
      'Yuck Pro Yearly',
      annualPrice,
      annualPriceStr,
      currencyCode,
      introductoryPrice: withTrial
          ? const IntroductoryPrice(0.0, 'Free', 'P7D', 1, PeriodUnit.day, 7)
          : null,
    ),
    ctx,
  );
  final lifetime = Package(
    r'$rc_lifetime',
    PackageType.lifetime,
    StoreProduct(
      'yuck_pro_lifetime',
      'Lifetime Pro',
      'Yuck Pro Lifetime',
      999.99,
      '₺999.99',
      currencyCode,
    ),
    ctx,
  );
  return Offering(
    'default',
    'Default offering',
    const {},
    [monthly, annual, lifetime],
    monthly: monthly,
    annual: annual,
    lifetime: lifetime,
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('PaywallScreen pure helpers', () {
    test('extractFreeTrialDays handles day, week, paid intro, and null', () {
      const freeDay = StoreProduct(
        'a',
        'd',
        't',
        29.99,
        r'$29.99',
        'USD',
        introductoryPrice:
            IntroductoryPrice(0.0, 'Free', 'P3D', 1, PeriodUnit.day, 3),
      );
      const freeWeek = StoreProduct(
        'b',
        'd',
        't',
        29.99,
        r'$29.99',
        'USD',
        introductoryPrice:
            IntroductoryPrice(0.0, 'Free', 'P1W', 2, PeriodUnit.week, 1),
      );
      const paidIntro = StoreProduct(
        'c',
        'd',
        't',
        29.99,
        r'$29.99',
        'USD',
        introductoryPrice:
            IntroductoryPrice(0.99, r'$0.99', 'P7D', 1, PeriodUnit.day, 7),
      );
      const noIntro = StoreProduct('d', 'd', 't', 29.99, r'$29.99', 'USD');

      expect(PaywallScreen.extractFreeTrialDays(freeDay), 3);
      expect(PaywallScreen.extractFreeTrialDays(freeWeek), 14);
      expect(PaywallScreen.extractFreeTrialDays(paidIntro), isNull);
      expect(PaywallScreen.extractFreeTrialDays(noIntro), isNull);
    });

    test('formatPerMonthPrice supports USD, TRY, SAR, EUR, GBP, and MXN', () {
      expect(
        PaywallScreen.formatPerMonthPrice(
          const StoreProduct('1', 'd', 't', 29.99, r'$29.99', 'USD'),
        ),
        r'$2.50',
      );
      expect(
        PaywallScreen.formatPerMonthPrice(
          const StoreProduct('2', 'd', 't', 359.88, '₺359.88', 'TRY'),
        ),
        '₺29.99',
      );
      expect(
        PaywallScreen.formatPerMonthPrice(
          const StoreProduct('3', 'd', 't', 119.88, 'SAR 119.88', 'SAR'),
        ),
        'SAR 9.99',
      );
      expect(
        PaywallScreen.formatPerMonthPrice(
          const StoreProduct('4', 'd', 't', 29.99, '29,99 €', 'EUR'),
        ),
        '2,50 €',
      );
      expect(
        PaywallScreen.formatPerMonthPrice(
          const StoreProduct('5', 'd', 't', 24.00, '£24.00', 'GBP'),
        ),
        '£2.00',
      );
      expect(
        PaywallScreen.formatPerMonthPrice(
          const StoreProduct('6', 'd', 't', 599.88, r'MX$599.88', 'MXN'),
        ),
        r'MX$49.99',
      );
    });

    test('computeAnnualSavingsPct computes clamped percentage when >= 5%', () {
      const monthly = StoreProduct('m', 'd', 't', 4.99, r'$4.99', 'USD');
      const annual = StoreProduct('a', 'd', 't', 29.99, r'$29.99', 'USD');
      const tinyDiff = StoreProduct('s', 'd', 't', 59.00, r'$59.00', 'USD');
      const extreme = StoreProduct('e', 'd', 't', 0.10, r'$0.10', 'USD');

      expect(PaywallScreen.computeAnnualSavingsPct(monthly, annual), 50);
      expect(PaywallScreen.computeAnnualSavingsPct(monthly, tinyDiff), isNull);
      expect(PaywallScreen.computeAnnualSavingsPct(monthly, extreme), 95);
      expect(PaywallScreen.computeAnnualSavingsPct(null, annual), isNull);
    });
  });

  testWidgets('PaywallScreen displays localized benefits, legal links, and onboarding free-scan exit', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          languageProvider.overrideWith((ref) => 'en'),
          userPlanProvider.overrideWith((ref) => UserPlan.free),
        ],
        child: const MaterialApp(
          home: PaywallScreen(isOnboarding: true),
        ),
      ),
    );

    // Flush platform channel MissingPluginException cleanly in test
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();

    expect(find.text('100% Ad-Free Experience'), findsNothing);
    expect(find.text('Unlimited barcode & label scans'), findsOneWidget);
    expect(find.text('Instant Clean Swaps & healthy alternatives'), findsOneWidget);
    expect(find.byKey(const Key('paywall_trust_strip')), findsOneWidget);
    expect(find.byKey(const Key('paywall_close_btn')), findsOneWidget);
    expect(tester.getSize(find.byKey(const Key('paywall_close_btn'))).width, greaterThanOrEqualTo(48));
    expect(tester.getSize(find.byKey(const Key('paywall_close_btn'))).height, greaterThanOrEqualTo(48));
    expect(find.byKey(const Key('paywall_skip_free_btn')), findsNothing);
    expect(find.text('Continue with 5 Free Scans'), findsNothing);
    expect(find.text('Terms of Service'), findsOneWidget);
    expect(find.text('Privacy Policy'), findsOneWidget);
  });

  testWidgets('PaywallScreen renders Arabic RTL localized copy cleanly', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          languageProvider.overrideWith((ref) => 'ar'),
          userPlanProvider.overrideWith((ref) => UserPlan.free),
        ],
        child: const MaterialApp(
          home: PaywallScreen(isOnboarding: true),
        ),
      ),
    );

    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('paywall_close_btn')), findsOneWidget);
    expect(find.text('المتابعة بـ 5 عمليات مسح مجانية'), findsNothing);
    expect(find.text('شروط الاستخدام'), findsOneWidget);
    expect(find.text('سياسة الخصوصية'), findsOneWidget);
  });

  testWidgets('PaywallScreen shows dynamic trial timeline, TRY per-month anchor & savings, and hides timeline on non-trial package', (tester) async {
    final offering = _buildTestOffering();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          languageProvider.overrideWith((ref) => 'en'),
          userPlanProvider.overrideWith((ref) => UserPlan.free),
        ],
        child: MaterialApp(
          home: PaywallScreen(
            isOnboarding: false,
            offeringOverride: offering,
            adsSupportedOverride: true,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Annual selected by default -> trial timeline visible with TRY currency (no per-month anchor or Save % badge)
    expect(find.byKey(const Key('paywall_trial_timeline')), findsOneWidget);
    expect(find.text('7-Day Free Trial'), findsOneWidget);
    expect(find.text('Save 50%'), findsNothing);
    expect(find.text('Only ₺29.99/mo'), findsNothing);
    expect(find.text('₺359.88'), findsOneWidget);
    expect(
      find.text('Unlock unlimited barcode & AI label scans — ₺0 due today.'),
      findsOneWidget,
    );
    expect(
      find.text('Renews at ₺359.88. Cancel anytime with no fee.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('paywall_trust_strip')), findsOneWidget);
    expect(find.text('Cancel anytime'), findsOneWidget);
    expect(find.text('Private & local'), findsOneWidget);
    expect(find.text('Restore anytime'), findsOneWidget);
    expect(find.byKey(const Key('paywall_primary_cta')), findsOneWidget);
    expect(find.text('Start Free Trial'), findsOneWidget);

    // Selecting lifetime (no trial) automatically hides trial timeline
    final lifetimeCard = find.byKey(const Key('paywall_pkg_lifetime'));
    await tester.ensureVisible(lifetimeCard);
    await tester.tap(lifetimeCard);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('paywall_trial_timeline')), findsNothing);
    expect(find.text('Get Yuck Pro'), findsOneWidget);
  });

  testWidgets('PaywallScreen omits ad-free feature on iOS and renders Arabic RTL offering cleanly', (tester) async {
    final offering = _buildTestOffering();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          languageProvider.overrideWith((ref) => 'ar'),
          userPlanProvider.overrideWith((ref) => UserPlan.free),
        ],
        child: MaterialApp(
          home: PaywallScreen(
            isOnboarding: true,
            offeringOverride: offering,
            adsSupportedOverride: false,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final dir = tester.widget<Directionality>(
      find.ancestor(
        of: find.byType(Scaffold),
        matching: find.byType(Directionality),
      ).first,
    );
    expect(dir.textDirection, TextDirection.rtl);

    // iOS omits paywall_feat_noads and shows paywall_feat_swaps
    expect(find.text('تجربة خالية تماماً من الإعلانات'), findsNothing);
    expect(find.text('بدائل نظيفة فورية ومنتجات صحية'), findsOneWidget);

    // Trial timeline & trust strip localized in Arabic (no per-month anchor or Save % badge)
    expect(find.byKey(const Key('paywall_trial_timeline')), findsOneWidget);
    expect(find.text('كيف تعمل تجربتك المجانية'), findsOneWidget);
    expect(find.text('وفّر 50%'), findsNothing);
    expect(find.text('فقط ₺29.99/شهرياً'), findsNothing);
    expect(find.text('إلغاء بأي وقت'), findsOneWidget);
    expect(find.text('خاص ومحلي'), findsOneWidget);
    expect(find.text('استعادة بأي وقت'), findsOneWidget);
  });

  test('PaywallScreen.extractFreeTrialDays detects Play Billing v5+ defaultOption.freePhase when introductoryPrice is null', () {
    const freePeriod = Period(PeriodUnit.day, 3, 'P3D');
    const freePhase = PricingPhase(
      freePeriod,
      RecurrenceMode.finiteRecurring,
      1,
      Price('Free', 0, 'USD'),
      OfferPaymentMode.freeTrial,
    );
    const defaultOption = SubscriptionOption(
      'yearly-plan:trial-3-days',
      'yearly:yearly-plan',
      'yearly',
      [freePhase],
      ['trial-3-days'],
      false,
      freePeriod,
      false,
      null,
      freePhase,
      freePhase,
      null,
      null,
    );
    const product = StoreProduct(
      'yearly:yearly-plan',
      'Annual Pro',
      'Yuck Pro Annual',
      19.99,
      r'$19.99',
      'USD',
      introductoryPrice: null,
      defaultOption: defaultOption,
    );

    expect(PaywallScreen.extractFreeTrialDays(product), 3);
  });

  test('PaywallScreen & RevenueCatService detect trial-3-days across subscriptionOptions when defaultOption is non-trial', () {
    const yearPeriod = Period(PeriodUnit.year, 1, 'P1Y');
    const freePeriod = Period(PeriodUnit.day, 3, 'P3D');
    const basePhase = PricingPhase(
      yearPeriod,
      RecurrenceMode.infiniteRecurring,
      null,
      Price(r'$19.99', 19990000, 'USD'),
      null,
    );
    const freePhase = PricingPhase(
      freePeriod,
      RecurrenceMode.finiteRecurring,
      1,
      Price('Free', 0, 'USD'),
      OfferPaymentMode.freeTrial,
    );
    const nonTrialDefault = SubscriptionOption(
      'yearly-plan',
      'yearly:yearly-plan',
      'yearly',
      [basePhase],
      [],
      true,
      yearPeriod,
      false,
      basePhase,
      null,
      null,
      null,
      null,
    );
    const trialOption = SubscriptionOption(
      'yearly-plan:trial-3-days',
      'yearly:yearly-plan',
      'yearly',
      [freePhase, basePhase],
      ['trial-3-days'],
      false,
      yearPeriod,
      false,
      basePhase,
      freePhase,
      freePhase,
      null,
      null,
    );
    const product = StoreProduct(
      'yearly:yearly-plan',
      'Master Plan',
      'Yuck Master Yearly',
      19.99,
      r'$19.99',
      'USD',
      introductoryPrice: null,
      defaultOption: nonTrialDefault,
      subscriptionOptions: [trialOption, nonTrialDefault],
    );

    expect(PaywallScreen.extractFreeTrialDays(product), 3);
    expect(RevenueCatService.findPreferredSubscriptionOption(product)?.id, 'yearly-plan:trial-3-days');
  });
}
