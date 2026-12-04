import SwiftUI
import UserNotifications
import RevenueCat

struct EmeraldPaywallView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    let isFromOnboarding: Bool
    var onDismissComplete: (() -> Void)? = nil

    @State private var selectedPlanAnnual: Bool = true
    @State private var reminderOptIn: Bool = true
    @State private var statusBanner: String? = nil

    private let purchase = PurchaseService.shared

    var body: some View {
        let annualPkg = purchase.currentOffering?.annual
            ?? purchase.currentOffering?.availablePackages.first(where: { $0.storeProduct.productIdentifier == PurchaseService.annualProductID })
        let monthlyPkg = purchase.currentOffering?.monthly
            ?? purchase.currentOffering?.availablePackages.first(where: { $0.storeProduct.productIdentifier == PurchaseService.monthlyProductID })

        let annualPriceText = annualPkg?.storeProduct.localizedPriceString ?? "$19.99"
        let monthlyPriceText = monthlyPkg?.storeProduct.localizedPriceString ?? "$2.99"

        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                // Hero Emerald Card with Close Button
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("YUCK! PRO")
                            .font(YuckTypography.caption)
                            .foregroundStyle(EmeraldPalette.mintWhisper)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(.white.opacity(0.14))
                            .clipShape(Capsule())

                        Spacer()

                        Button {
                            closePaywall()
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(.white.opacity(0.16))
                                    .frame(width: 34, height: 34)
                                YuckIconView(icon: .closeCross, size: 14, color: .white)
                            }
                        }
                        .accessibilityLabel("Close Paywall")
                    }

                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(appState.t("paywall_title"))
                                .font(YuckTypography.screenTitle)
                                .foregroundStyle(.white)
                            Text("Unlimited scans, cleaner swaps, AI dietitian & zero ads forever.")
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(EmeraldPalette.mintWhisper)
                        }
                        FloatingSpotArt(name: "art_paywall_pro_botanical", size: 84)
                    }
                }
                .padding(20)
                .background(
                    LinearGradient(
                        colors: [EmeraldPalette.deepForest, Color(hex: 0x0C4536)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .shadow(color: EmeraldPalette.deepForest.opacity(0.24), radius: 14, y: 6)

                // Clear 3 Benefits Card
                YuckCard(padding: 16) {
                    VStack(spacing: 0) {
                        YuckListRow(
                            icon: .scanFrame,
                            iconTint: EmeraldPalette.vibrant,
                            title: "Unlimited barcode & label scans",
                            subtitle: "Check every aisle without running out of daily scans"
                        ) { EmptyView() }

                        YuckListRow(
                            icon: .dietitianSpark,
                            iconTint: EmeraldPalette.deepForest,
                            title: "Personal AI Nutrition & Skin Helper",
                            subtitle: "Ask questions about any product or ingredient list"
                        ) { EmptyView() }

                        YuckListRow(
                            icon: .checklistSprout,
                            iconTint: EmeraldPalette.vibrant,
                            title: "Clean swaps & side-by-side compare",
                            subtitle: "Track healthier grocery and skincare upgrades",
                            showDivider: false
                        ) { EmptyView() }
                    }
                }

                // Plan Cards (Guideline 3.1.2 Transparent Pricing)
                VStack(spacing: 12) {
                    planCard(
                        selected: selectedPlanAnnual,
                        badge: "BEST VALUE · 3-DAY FREE TRIAL",
                        title: "\(annualPriceText) / year",
                        detail: "3 days free, then \(annualPriceText) billed yearly. Cancel anytime."
                    ) {
                        withAnimation(YuckMotion.snappy) { selectedPlanAnnual = true }
                    }

                    planCard(
                        selected: !selectedPlanAnnual,
                        badge: "MONTHLY",
                        title: "\(monthlyPriceText) / month",
                        detail: "Billed monthly at \(monthlyPriceText). Cancel anytime."
                    ) {
                        withAnimation(YuckMotion.snappy) { selectedPlanAnnual = false }
                    }
                }

                // Gentle Trial Reminder Toggle
                YuckCard(padding: 14) {
                    Toggle(isOn: $reminderOptIn) {
                        HStack(spacing: 12) {
                            YuckIconView(icon: .bellDigest, size: 18, color: EmeraldPalette.deepForest)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Remind me before my trial ends")
                                    .font(YuckTypography.listTitle)
                                    .foregroundStyle(theme.ink)
                                Text("Heads-up alert 24 hours before billing starts")
                                    .font(YuckTypography.caption)
                                    .foregroundStyle(theme.subtleInk)
                            }
                        }
                    }
                    .tint(EmeraldPalette.vibrant)
                }

                if let statusBanner {
                    Text(statusBanner)
                        .font(YuckTypography.proseSmall)
                        .foregroundStyle(theme.warnInk)
                        .padding(.horizontal, 4)
                }

                // Primary CTA + Free Continuation + Legal
                VStack(spacing: 10) {
                    YuckPrimaryButton(
                        title: selectedPlanAnnual
                            ? "Try 3 Days Free (\(annualPriceText)/yr)"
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
                                statusBanner = "Loading App Store products — please retry or continue free."
                                await purchase.refreshCustomerAndOfferings()
                            }
                        }
                    }

                    YuckSecondaryButton(title: appState.t("paywall_free_scans")) {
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
                    .font(YuckTypography.caption)
                    .foregroundStyle(theme.subtleInk)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
                }
            }
            .padding(20)
            .padding(.bottom, 16)
        }
        .background(theme.canvas.ignoresSafeArea())
        .onAppear {
            AnalyticsService.shared.track("paywall_viewed", props: ["from_onboarding": isFromOnboarding])
        }
    }

    private func planCard(selected: Bool, badge: String, title: String, detail: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(badge)
                        .font(YuckTypography.caption)
                        .foregroundStyle(selected ? EmeraldPalette.vibrant : theme.subtleInk)
                    Text(title)
                        .font(YuckTypography.tabularLarge)
                        .foregroundStyle(theme.ink)
                    Text(detail)
                        .font(YuckTypography.proseSmall)
                        .foregroundStyle(theme.subtleInk)
                }
                Spacer()
                BotanicalCheckCircle(checked: selected)
            }
            .padding(16)
            .background(selected ? theme.mistBand : theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(selected ? EmeraldPalette.vibrant : theme.hairline, lineWidth: selected ? 2 : 1)
            }
        }
        .buttonStyle(TactilePressStyle())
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
            content.body = "Your 3-day Pro trial ends tomorrow. Manage anytime in Apple Settings."
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 48 * 3600, repeats: false)
            let req = UNNotificationRequest(identifier: "yuck_trial_day2_reminder", content: content, trigger: trigger)
            center.add(req)
        }
    }
}
