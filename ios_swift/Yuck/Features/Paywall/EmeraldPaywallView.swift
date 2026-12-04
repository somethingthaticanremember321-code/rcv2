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
            VStack(alignment: .leading, spacing: 14) {
                // Compact Rounded Emerald Hero Card (clean vector icon emblem — no pasted white panes)
                VStack(alignment: .leading, spacing: 10) {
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
                                    .frame(width: 32, height: 32)
                                YuckIconView(icon: .closeCross, size: 13, color: .white)
                            }
                        }
                        .accessibilityLabel("Close Paywall")
                    }

                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(appState.t("paywall_title"))
                                .font(YuckTypography.dmSans(24, weight: .bold))
                                .foregroundStyle(.white)
                            Text("Unlimited scans, clean swaps & Yuck AI — zero ads forever.")
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(EmeraldPalette.mintWhisper)
                        }
                        Spacer(minLength: 4)
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.14))
                                .frame(width: 60, height: 60)
                            FloatingSpotArt(name: "art_swap_winner_crown", size: 48)
                        }
                    }
                }
                .padding(18)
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
                YuckCard(padding: 14) {
                    VStack(spacing: 0) {
                        YuckListRow(
                            icon: .scanFrame,
                            iconTint: EmeraldPalette.vibrant,
                            title: "Unlimited barcode & label scans",
                            subtitle: "Check every aisle without daily caps"
                        ) { EmptyView() }

                        YuckListRow(
                            icon: .dietitianSpark,
                            iconTint: EmeraldPalette.vibrant,
                            title: "Personal AI food & skincare helper",
                            subtitle: "Instant plain-English answers & label help"
                        ) { EmptyView() }

                        YuckListRow(
                            icon: .checklistSprout,
                            iconTint: EmeraldPalette.vibrant,
                            title: "Track swaps & compare items",
                            subtitle: "Side-by-side winners and clean grocery list",
                            showDivider: false
                        ) { EmptyView() }
                    }
                }

                // Compact Plan Cards (Both fully visible above sticky CTA)
                VStack(spacing: 10) {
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
                YuckCard(padding: 12) {
                    Toggle(isOn: $reminderOptIn) {
                        HStack(spacing: 10) {
                            YuckIconView(icon: .bellDigest, size: 17, color: theme.interactiveTint)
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
            .padding(.top, 10)
            .padding(.bottom, 16)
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

    private func planCard(selected: Bool, badge: String, title: String, detail: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(badge)
                        .font(YuckTypography.caption)
                        .foregroundStyle(selected ? EmeraldPalette.vibrant : theme.subtleInk)
                    Text(title)
                        .font(YuckTypography.dmSans(22, weight: .bold).monospacedDigit())
                        .foregroundStyle(theme.ink)
                    Text(detail)
                        .font(YuckTypography.caption)
                        .foregroundStyle(theme.subtleInk)
                }
                Spacer()
                BotanicalCheckCircle(checked: selected)
            }
            .padding(14)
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
