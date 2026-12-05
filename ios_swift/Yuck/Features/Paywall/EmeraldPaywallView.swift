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
            VStack(alignment: .leading, spacing: 8) {
                // Compact Rounded Emerald Hero Card
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("YUCK! PRO")
                            .font(YuckTypography.caption)
                            .foregroundStyle(EmeraldPalette.mintWhisper)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(.white.opacity(0.14))
                            .clipShape(Capsule())

                        Spacer()

                        Button {
                            closePaywall()
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(.white.opacity(0.16))
                                    .frame(width: 30, height: 30)
                                YuckIconView(icon: .closeCross, size: 12, color: .white)
                            }
                        }
                        .accessibilityLabel("Close Paywall")
                    }

                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(appState.t("paywall_title"))
                                .font(YuckTypography.dmSans(20, weight: .bold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                            Text("Unlimited scans, swaps & Yuck AI — zero ads.")
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(EmeraldPalette.mintWhisper)
                        }
                        Spacer(minLength: 4)
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.14))
                                .frame(width: 46, height: 46)
                            FloatingSpotArt(name: "art_swap_winner_crown", size: 36)
                        }
                    }
                }
                .padding(13)
                .background(
                    LinearGradient(
                        colors: [EmeraldPalette.deepForest, Color(hex: 0x0C4536)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .shadow(color: EmeraldPalette.deepForest.opacity(0.22), radius: 12, y: 5)

                // Concise 3 Benefits Card
                YuckCard(padding: 12) {
                    VStack(spacing: 10) {
                        compactBenefitRow(icon: .scanFrame, title: "Unlimited barcode & label scans", subtitle: "Check every aisle with no daily limits")
                        YuckDivider(leadingInset: 38)
                        compactBenefitRow(icon: .dietitianSpark, title: "Personal AI food & skincare helper", subtitle: "Instant plain-English ingredient answers")
                        YuckDivider(leadingInset: 38)
                        compactBenefitRow(icon: .checklistSprout, title: "Track swaps & compare items", subtitle: "Side-by-side winners and clean grocery list")
                    }
                }

                // Compact Plan Cards (Both fit cleanly above sticky CTA)
                VStack(spacing: 8) {
                    planCard(
                        selected: selectedPlanAnnual,
                        badge: "BEST VALUE · 3-DAY FREE TRIAL",
                        title: "\(annualPriceText) / year",
                        detail: "3 days free, then \(annualPriceText)/year. Cancel anytime."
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

                // Trial Reminder Toggle
                YuckCard(padding: 8) {
                    Toggle(isOn: $reminderOptIn) {
                        HStack(spacing: 10) {
                            YuckIconView(icon: .bellDigest, size: 15, color: theme.interactiveTint)
                            Text("Remind me 24h before trial ends")
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(theme.ink)
                        }
                    }
                    .tint(EmeraldPalette.vibrant)
                }

                if let statusBanner {
                    Text(statusBanner)
                        .font(YuckTypography.proseSmall)
                        .foregroundStyle(theme.warnInk)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 2)
            .padding(.bottom, 6)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 8) {
                LinearGradient(
                    colors: [theme.canvas.opacity(0), theme.canvas.opacity(0.96), theme.canvas],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 12)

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

                Button(appState.t("paywall_free_scans")) {
                    closePaywall()
                }
                .font(YuckTypography.proseSmall)
                .foregroundStyle(theme.ink)
                .padding(.vertical, 4)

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
                .padding(.bottom, 10)
            }
            .padding(.horizontal, 20)
            .background(theme.canvas)
        }
        .background(theme.canvas.ignoresSafeArea())
        .onAppear {
            AnalyticsService.shared.track("paywall_viewed", props: ["from_onboarding": isFromOnboarding])
        }
    }

    private func compactBenefitRow(icon: YuckIcon, title: String, subtitle: String) -> some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(EmeraldPalette.vibrant.opacity(0.12))
                    .frame(width: 28, height: 28)
                YuckIconView(icon: icon, size: 14, color: EmeraldPalette.vibrant)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(YuckTypography.nunito(13.5, weight: .bold))
                    .foregroundStyle(theme.ink)
                Text(subtitle)
                    .font(YuckTypography.nunito(11.5, weight: .medium))
                    .foregroundStyle(theme.subtleInk)
            }
            Spacer(minLength: 0)
        }
    }

    private func planCard(selected: Bool, badge: String, title: String, detail: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text(badge)
                        .font(YuckTypography.caption)
                        .foregroundStyle(selected ? EmeraldPalette.vibrant : theme.subtleInk)
                    Text(title)
                        .font(YuckTypography.dmSans(20, weight: .bold).monospacedDigit())
                        .foregroundStyle(theme.ink)
                    Text(detail)
                        .font(YuckTypography.caption)
                        .foregroundStyle(theme.subtleInk)
                }
                Spacer()
                BotanicalCheckCircle(checked: selected)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(selected ? theme.mistBand : theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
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
