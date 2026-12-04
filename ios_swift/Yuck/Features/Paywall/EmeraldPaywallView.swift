import SwiftUI
import UserNotifications
import RevenueCat

struct EmeraldPaywallView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    let isFromOnboarding: Bool
    var onDismissComplete: (() -> Void)? = nil

    @State private var beat: Int
    @State private var selectedPlanAnnual: Bool = true
    @State private var reminderOptIn: Bool = true
    @State private var statusBanner: String? = nil

    private let purchase = PurchaseService.shared

    init(isFromOnboarding: Bool, onDismissComplete: (() -> Void)? = nil) {
        self.isFromOnboarding = isFromOnboarding
        self.onDismissComplete = onDismissComplete
        _beat = State(initialValue: isFromOnboarding ? 1 : 3)
    }

    var body: some View {
        ZStack {
            theme.canvas.ignoresSafeArea()

            switch beat {
            case 1:
                beat1Promise
            case 2:
                beat2TrialReminder
            default:
                beat3Offer
            }
        }
        .onAppear {
            AnalyticsService.shared.track("paywall_viewed", props: [
                "from_onboarding": isFromOnboarding,
                "initial_beat": beat
            ])
        }
    }

    // MARK: - Beat 1: Try Free Promise
    private var beat1Promise: some View {
        VStack(spacing: 0) {
            EditorialBand(background: EmeraldPalette.deepForest, verticalPadding: 32) {
                HStack {
                    Text("YUCK! PRO")
                        .editorialEyebrow(EmeraldPalette.mintWhisper)
                    Spacer()
                    EditorialSpotArt(name: "art_paywall_pro_botanical", size: 78, onDarkSurface: true)
                }
                Spacer().frame(height: 16)
                Text("We want you to try Yuck! for free.")
                    .font(YuckTypography.editorialDisplay)
                    .foregroundStyle(.white)
                Spacer().frame(height: 10)
                Text("Unlock full-depth AI food & skincare decoding, Better-Scans upgrades, and side-by-side comparison — with zero ads forever.")
                    .font(YuckTypography.prose)
                    .foregroundStyle(EmeraldPalette.mintWhisper)
            }

            VStack(alignment: .leading, spacing: 14) {
                AccentRailRow(railColor: EmeraldPalette.vibrant, eyebrow: "ZERO RISK", title: "3-Day Full Pro Trial", subtitle: "Explore every scanner mode, OCR reader & Dietitian.", icon: .shieldCheck) { EmptyView() }
                AccentRailRow(railColor: EmeraldPalette.deepForest, eyebrow: "100% AD-FREE", title: "Zero Interruptions", subtitle: "Clean editorial speed in every grocery & beauty aisle.", icon: .botanicalLeaf, showHairline: false) { EmptyView() }
            }
            .padding(.horizontal, 22)
            .padding(.top, 24)

            Spacer()

            VStack(spacing: 10) {
                Text("NO PAYMENT DUE NOW")
                    .editorialEyebrow(EmeraldPalette.vibrant)
                EditorialPrimaryButton(title: "Continue") {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { beat = 2 }
                }
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 20)
        }
    }

    // MARK: - Beat 2: Trial Reminder Assurance
    private var beat2TrialReminder: some View {
        VStack(spacing: 0) {
            Spacer()
            EditorialSpotArt(name: "art_report_trend_leaf", size: 150)

            VStack(spacing: 12) {
                Text("TRANSPARENT BILLING PROMISE")
                    .editorialEyebrow(EmeraldPalette.vibrant)
                Text("We'll remind you before your trial ends.")
                    .font(YuckTypography.editorialDisplay)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(theme.ink)
                Text("Zero surprise renewals. Keep tracking clean swaps or cancel anytime right inside Apple Settings.")
                    .font(YuckTypography.prose)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(theme.subtleInk)
            }
            .padding(.horizontal, 28)

            Spacer().frame(height: 28)
            EditorialBand(background: theme.softBand) {
                Toggle(isOn: $reminderOptIn) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("24-Hour Trial Renewal Notice")
                            .font(YuckTypography.listTitle)
                            .foregroundStyle(theme.ink)
                        Text("Local reminder on Day 2 before billing starts")
                            .font(YuckTypography.proseSmall)
                            .foregroundStyle(theme.subtleInk)
                    }
                }
                .tint(EmeraldPalette.vibrant)
            }

            Spacer()

            VStack(spacing: 10) {
                EditorialPrimaryButton(title: "Continue") {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { beat = 3 }
                }
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 20)
        }
    }

    // MARK: - Beat 3: Transparent Guideline-3.1.2-Compliant Offer
    private var beat3Offer: some View {
        let annualPkg = purchase.currentOffering?.annual
            ?? purchase.currentOffering?.availablePackages.first(where: { $0.storeProduct.productIdentifier == PurchaseService.annualProductID })
        let monthlyPkg = purchase.currentOffering?.monthly
            ?? purchase.currentOffering?.availablePackages.first(where: { $0.storeProduct.productIdentifier == PurchaseService.monthlyProductID })

        let annualPriceText = annualPkg?.storeProduct.localizedPriceString ?? "$19.99"
        let monthlyPriceText = monthlyPkg?.storeProduct.localizedPriceString ?? "$2.99"

        return ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                EditorialBand(background: EmeraldPalette.deepForest, verticalPadding: 24) {
                    HStack {
                        Text("YUCK! PRO ACCESS")
                            .editorialEyebrow(EmeraldPalette.mintWhisper)
                        Spacer()
                        Button {
                            closePaywall()
                        } label: {
                            YuckIconView(icon: .closeCross, size: 17, color: .white.opacity(0.85))
                                .frame(width: 40, height: 40)
                        }
                        .accessibilityLabel("Close Paywall")
                    }

                    HStack(alignment: .center, spacing: 12) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(appState.t("paywall_title"))
                                .font(YuckTypography.editorialDisplay)
                                .foregroundStyle(.white)
                            Text("Unlimited Barcode, Back-Label OCR, AI Dietitian & Better-Scans Upgrades.")
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(EmeraldPalette.mintWhisper)
                        }
                        EditorialSpotArt(name: "art_paywall_pro_botanical", size: 74, onDarkSurface: true)
                    }
                }

                // Feature Ledger (Zero Boxes)
                VStack(spacing: 0) {
                    AccentRailRow(railColor: EmeraldPalette.vibrant, eyebrow: "UNLIMITED SCANS", title: "Barcode, Label OCR & Shelf Compare", subtitle: nil, icon: .scanFrame) { EmptyView() }
                    AccentRailRow(railColor: EmeraldPalette.vibrant, eyebrow: "AI SPECIALIST", title: "Full-Depth DeepSeek Dietitian & Chemist", subtitle: nil, icon: .dietitianSpark) { EmptyView() }
                    AccentRailRow(railColor: EmeraldPalette.vibrant, eyebrow: "CLEAN SHOPPING", title: "Better-Scans Upgrades & Category Winners", subtitle: nil, icon: .checklistSprout, showHairline: false) { EmptyView() }
                }
                .padding(.horizontal, 22)
                .padding(.top, 10)

                // Plan Selector — Full Billed Price Clearly Prominent (Guideline 3.1.2)
                VStack(spacing: 0) {
                    Button {
                        selectedPlanAnnual = true
                    } label: {
                        EditorialBand(background: selectedPlanAnnual ? theme.mistBand : theme.canvas, verticalPadding: 16) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("BEST VALUE · 3-DAY FREE TRIAL")
                                        .editorialEyebrow(EmeraldPalette.vibrant)
                                    Text("\(annualPriceText) / year")
                                        .font(YuckTypography.tabularLarge)
                                        .foregroundStyle(theme.ink)
                                    Text("3-day free trial, then \(annualPriceText) billed annually. Cancel anytime.")
                                        .font(YuckTypography.proseSmall)
                                        .foregroundStyle(theme.subtleInk)
                                }
                                Spacer()
                                BotanicalCheckCircle(checked: selectedPlanAnnual)
                            }
                        }
                    }
                    .buttonStyle(.plain)

                    HairlineRule()

                    Button {
                        selectedPlanAnnual = false
                    } label: {
                        EditorialBand(background: !selectedPlanAnnual ? theme.mistBand : theme.canvas, verticalPadding: 16) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("MONTHLY FLEX")
                                        .editorialEyebrow(theme.subtleInk)
                                    Text("\(monthlyPriceText) / month")
                                        .font(YuckTypography.tabularNumber)
                                        .foregroundStyle(theme.ink)
                                    Text("Billed monthly at \(monthlyPriceText). Cancel anytime.")
                                        .font(YuckTypography.proseSmall)
                                        .foregroundStyle(theme.subtleInk)
                                }
                                Spacer()
                                BotanicalCheckCircle(checked: !selectedPlanAnnual)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 12)

                if let statusBanner {
                    Text(statusBanner)
                        .font(YuckTypography.proseSmall)
                        .foregroundStyle(theme.warnInk)
                        .padding(.horizontal, 22)
                        .padding(.top, 10)
                }

                VStack(spacing: 12) {
                    EditorialPrimaryButton(
                        title: selectedPlanAnnual
                            ? "Start 3-Day Free Trial (\(annualPriceText)/yr)"
                            : "Subscribe Monthly (\(monthlyPriceText)/mo)",
                        icon: .arrowRight,
                        isDisabled: purchase.isLoading
                    ) {
                        Task {
                            let targetPkg = selectedPlanAnnual ? annualPkg : monthlyPkg
                            if let pkg = targetPkg {
                                let ok = await purchase.purchase(package: pkg)
                                if ok {
                                    if reminderOptIn && selectedPlanAnnual {
                                        scheduleTrialReminderIfAuthorized()
                                    }
                                    closePaywall()
                                } else if let err = purchase.lastError {
                                    statusBanner = err
                                }
                            } else {
                                statusBanner = "Loading App Store products — please retry or continue with 5 free scans."
                                await purchase.refreshCustomerAndOfferings()
                            }
                        }
                    }

                    EditorialSecondaryButton(title: appState.t("paywall_free_scans")) {
                        closePaywall()
                    }

                    HStack(spacing: 18) {
                        Button(appState.t("restore_purchases")) {
                            Task {
                                let restored = await purchase.restorePurchases()
                                statusBanner = restored ? "Pro restored ✓" : "No active subscription found for this Apple ID."
                                if restored { closePaywall() }
                            }
                        }
                        if let termsURL = URL(string: "https://yuck-5e75e.web.app/terms") {
                            Link(appState.t("terms_of_use"), destination: termsURL)
                        }
                        if let privacyURL = URL(string: "https://yuck-5e75e.web.app/privacy") {
                            Link(appState.t("privacy_policy"), destination: privacyURL)
                        }
                    }
                    .font(YuckTypography.metadata)
                    .foregroundStyle(theme.subtleInk)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 6)
                }
                .padding(22)
            }
        }
    }

    private func closePaywall() {
        if let onDismissComplete {
            onDismissComplete()
        } else {
            dismiss()
        }
    }

    private func scheduleTrialReminderIfAuthorized() {
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }
            let content = UNMutableNotificationContent()
            content.title = "Yuck! Free Trial Reminder"
            content.body = "Your 3-day Pro trial ends tomorrow. Review or manage anytime in Apple Settings."
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 48 * 3600, repeats: false)
            let req = UNNotificationRequest(identifier: "yuck_trial_day2_reminder", content: content, trigger: trigger)
            center.add(req)
        }
    }
}
