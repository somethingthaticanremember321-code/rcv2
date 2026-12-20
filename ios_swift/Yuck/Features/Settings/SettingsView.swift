import SwiftUI

struct SettingsView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    var isModal: Bool = false

    @State private var newBlacklistItem: String = ""
    @State private var restoreStatus: String? = nil
    @State private var showPaywallSheet: Bool = false
    @State private var showReportsSheet: Bool = false
    @State private var showMethodologySheet: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Settings")
                        .font(YuckTypography.screenTitle)
                        .foregroundStyle(theme.ink)
                        .padding(.horizontal, 4)

                    // Profile Card: Health Goal + Diet + Skin Type (Dual Food & Cosmetic!)
                    YuckCard(padding: 14) {
                        VStack(spacing: 0) {
                            YuckListRow(
                                icon: .appleWhole,
                                iconTint: EmeraldPalette.vibrant,
                                title: "Health Focus",
                                subtitle: appState.profile.goals.first?.plainTitle ?? "Eat cleaner food"
                            ) {
                                Menu("Change") {
                                    ForEach(HealthGoal.allCases) { goal in
                                        Button(goal.plainTitle) {
                                            appState.profile.goals = [goal]
                                        }
                                    }
                                }
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(EmeraldPalette.vibrant)
                            }

                            YuckListRow(
                                icon: .checklistSprout,
                                iconTint: EmeraldPalette.deepForest,
                                title: "Dietary Preference",
                                subtitle: appState.profile.diet.plainTitle
                            ) {
                                Menu("Change") {
                                    ForEach(DietFramework.allCases) { diet in
                                        Button(diet.plainTitle) {
                                            appState.profile.diet = diet
                                        }
                                    }
                                }
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(EmeraldPalette.vibrant)
                            }

                            YuckListRow(
                                icon: .cosmeticDrop,
                                iconTint: EmeraldPalette.vibrant,
                                title: "Your Skin Type",
                                subtitle: appState.profile.skinProfile.plainTitle,
                                showDivider: false
                            ) {
                                Menu("Change") {
                                    ForEach(SkinProfile.allCases) { skin in
                                        Button(skin.plainTitle) {
                                            appState.profile.skinProfile = skin
                                        }
                                    }
                                }
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(EmeraldPalette.vibrant)
                            }
                        }
                    }

                    // Appearance, Serving Mode & Feedback Tone
                    YuckCard(padding: 16) {
                        VStack(spacing: 0) {
                            YuckListRow(
                                icon: appState.profile.colorTheme == .lightEmerald ? .sunLight : .moonDark,
                                iconTint: EmeraldPalette.vibrant,
                                title: "Dark Theme",
                                subtitle: appState.profile.colorTheme == .lightEmerald ? "Clean white theme active" : "OLED dark theme active"
                            ) {
                                Toggle("", isOn: Binding(
                                    get: { appState.profile.colorTheme == .deepPineDark },
                                    set: { appState.profile.colorTheme = $0 ? .deepPineDark : .lightEmerald }
                                ))
                                .labelsHidden()
                                .tint(EmeraldPalette.vibrant)
                            }

                            YuckListRow(
                                icon: .globeLang,
                                iconTint: EmeraldPalette.deepForest,
                                title: "Language",
                                subtitle: appState.appLanguage.displayName
                            ) {
                                Menu("Change") {
                                    ForEach(AppLanguage.allCases) { lang in
                                        Button(lang.displayName) {
                                            appState.profile.languageCode = lang.rawValue
                                        }
                                    }
                                }
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(EmeraldPalette.vibrant)
                            }

                            YuckListRow(
                                icon: .compareScale,
                                iconTint: EmeraldPalette.vibrant,
                                title: "Default Serving View",
                                subtitle: appState.profile.usePerServing ? "Per Serving when available" : "Per 100 g standard"
                            ) {
                                Toggle("", isOn: Binding(
                                    get: { appState.profile.usePerServing },
                                    set: { appState.profile.usePerServing = $0 }
                                ))
                                .labelsHidden()
                                .tint(EmeraldPalette.vibrant)
                            }

                            YuckListRow(
                                icon: .dietitianSpark,
                                iconTint: EmeraldPalette.deepForest,
                                title: "AI Roast & Tone",
                                subtitle: appState.profile.showFunnyRoast ? appState.profile.aiPersonality.plainTitle : "Serious clinical mode",
                                showDivider: false
                            ) {
                                Menu("Change") {
                                    Button(appState.profile.showFunnyRoast ? "Turn Off Roast" : "Turn On Roast") {
                                        appState.profile.showFunnyRoast.toggle()
                                    }
                                    ForEach(AIPersonality.allCases) { mood in
                                        Button(mood.plainTitle) {
                                            appState.profile.showFunnyRoast = true
                                            appState.profile.aiPersonality = mood
                                        }
                                    }
                                }
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(EmeraldPalette.vibrant)
                            }
                        }
                    }

                    // Reports & Ingredient Guides Card
                    YuckCard(padding: 16) {
                        VStack(spacing: 0) {
                            Button {
                                showReportsSheet = true
                            } label: {
                                YuckListRow(
                                    icon: .pantryJar,
                                    iconTint: EmeraldPalette.deepForest,
                                    title: "Weekly & Monthly Reports",
                                    subtitle: "Score trends, clean swaps & exposure breakdown"
                                ) {
                                    YuckIconView(icon: .arrowRight, size: 14, color: theme.subtleInk)
                                }
                            }
                            .buttonStyle(.plain)

                            NavigationLink {
                                LearnGuideView()
                            } label: {
                                YuckListRow(
                                    icon: .flaskToxin,
                                    iconTint: EmeraldPalette.vibrant,
                                    title: "Ingredients & Additives Guide",
                                    subtitle: "Learn about E-numbers, seed oils & cosmetic INCI",
                                    showDivider: true
                                ) {
                                    YuckIconView(icon: .arrowRight, size: 14, color: theme.subtleInk)
                                }
                            }
                            .buttonStyle(.plain)

                            Button {
                                showMethodologySheet = true
                            } label: {
                                YuckListRow(
                                    icon: .shieldCheck,
                                    iconTint: EmeraldPalette.vibrant,
                                    title: "How Yuck! Scores",
                                    subtitle: "Scoring formula, allergen notice & OpenFoodFacts ODbL",
                                    showDivider: false
                                ) {
                                    YuckIconView(icon: .arrowRight, size: 14, color: theme.subtleInk)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Avoid List Card
                    YuckCard(padding: 16) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Ingredients I always avoid (\(appState.profile.personalBlacklist.count))")
                                .font(YuckTypography.subheadline)
                                .foregroundStyle(theme.ink)

                            HStack(spacing: 8) {
                                TextField("Add ingredient (e.g. Fragrance, Soy)...", text: $newBlacklistItem)
                                    .font(YuckTypography.proseSmall)
                                    .padding(.horizontal, 12)
                                    .frame(height: 40)
                                    .background(theme.softBand)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                                Button("Add") {
                                    appState.toggleBlacklistToken(newBlacklistItem)
                                    newBlacklistItem = ""
                                }
                                .font(YuckTypography.caption)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 14)
                                .frame(height: 40)
                                .background(EmeraldPalette.deepForest)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }

                            ForEach(Array(appState.profile.personalBlacklist.enumerated()), id: \.element) { idx, token in
                                YuckListRow(
                                    leadingDotColor: theme.badInk,
                                    title: token,
                                    showDivider: idx < appState.profile.personalBlacklist.count - 1
                                ) {
                                    Button {
                                        appState.toggleBlacklistToken(token)
                                    } label: {
                                        YuckIconView(icon: .closeCross, size: 13, color: theme.subtleInk)
                                            .frame(width: 30, height: 30)
                                    }
                                }
                            }
                        }
                    }

                    // Account & Legal Card
                    YuckCard(padding: 16) {
                        VStack(spacing: 0) {
                            Button {
                                showPaywallSheet = true
                            } label: {
                                YuckListRow(
                                    icon: .crownWinner,
                                    iconTint: EmeraldPalette.vibrant,
                                    title: appState.isPro ? "Yuck! Pro Active" : "Upgrade to Yuck! Pro",
                                    subtitle: appState.isPro ? "Unlimited ad-free scans & AI" : "\(appState.remainingFreeScans) free scans remaining"
                                ) {
                                    YuckIconView(icon: .arrowRight, size: 14, color: theme.subtleInk)
                                }
                            }
                            .buttonStyle(.plain)

                            Button {
                                Task {
                                    let ok = await PurchaseService.shared.restorePurchases()
                                    restoreStatus = ok ? "Pro restored ✓" : "No active subscription found."
                                }
                            } label: {
                                YuckListRow(
                                    icon: .shieldCheck,
                                    iconTint: EmeraldPalette.deepForest,
                                    title: appState.t("restore_purchases"),
                                    subtitle: restoreStatus
                                ) { EmptyView() }
                            }
                            .buttonStyle(.plain)

                            if let rate = URL(string: "https://apps.apple.com/app/id6840601343?action=write-review") {
                                Link(destination: rate) {
                                    YuckListRow(
                                        icon: .heartSave,
                                        iconTint: EmeraldPalette.deepForest,
                                        title: appState.t("rate_yuck")
                                    ) {
                                        YuckIconView(icon: .arrowRight, size: 14, color: theme.subtleInk)
                                    }
                                }
                            }

                            if let privacy = URL(string: "https://yuck-5e75e.web.app/privacy") {
                                Link(destination: privacy) {
                                    YuckListRow(
                                        icon: .lockPrivate,
                                        iconTint: theme.subtleInk,
                                        title: appState.t("privacy_policy")
                                    ) {
                                        YuckIconView(icon: .arrowRight, size: 14, color: theme.subtleInk)
                                    }
                                }
                            }

                            if let terms = URL(string: "https://yuck-5e75e.web.app/terms") {
                                Link(destination: terms) {
                                    YuckListRow(
                                        icon: .ocrDocument,
                                        iconTint: theme.subtleInk,
                                        title: appState.t("terms_of_use")
                                    ) {
                                        YuckIconView(icon: .arrowRight, size: 14, color: theme.subtleInk)
                                    }
                                }
                            }

                            Button {
                                appState.profile.hasCompletedOnboarding = false
                                if isModal { dismiss() }
                            } label: {
                                YuckListRow(
                                    icon: .homeLeaf,
                                    iconTint: EmeraldPalette.vibrant,
                                    title: "Replay Welcome Guide",
                                    subtitle: "Re-pick your food & skin goals",
                                    showDivider: false
                                ) {
                                    YuckIconView(icon: .arrowRight, size: 14, color: theme.subtleInk)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 28)
            }
            .background(theme.canvas)
            .toolbar {
                if isModal {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { dismiss() } label: {
                            ZStack {
                                Circle().fill(theme.card).frame(width: 34, height: 34)
                                YuckIconView(icon: .closeCross, size: 14, color: theme.ink)
                            }
                        }
                    }
                }
            }
            .sheet(isPresented: $showPaywallSheet) {
                EmeraldPaywallView(isFromOnboarding: false)
            }
            .sheet(isPresented: $showReportsSheet) {
                PantryReportsView()
            }
            .sheet(isPresented: $showMethodologySheet) {
                MethodologySheetView()
            }
        }
    }
}
