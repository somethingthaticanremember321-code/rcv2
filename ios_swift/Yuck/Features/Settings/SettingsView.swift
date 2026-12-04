import SwiftUI

struct SettingsView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    @State private var newBlacklistItem: String = ""
    @State private var restoreStatus: String? = nil
    @State private var showPaywallSheet: Bool = false

    var body: some View {
        @Bindable var bindable = appState

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    EditorialBand(background: theme.softBand, verticalPadding: 20) {
                        Text("YUCK! PREFERENCES")
                            .editorialEyebrow(EmeraldPalette.vibrant)
                        Text("Theme, Shield & Account")
                            .font(YuckTypography.editorialDisplay)
                            .foregroundStyle(theme.ink)
                    }

                    // Theme & Language
                    VStack(alignment: .leading, spacing: 10) {
                        Text("APPEARANCE & LANGUAGE")
                            .editorialEyebrow(EmeraldPalette.vibrant)
                            .padding(.top, 20)

                        AccentRailRow(railColor: EmeraldPalette.vibrant, eyebrow: "THEME", title: appState.profile.colorTheme == .lightEmerald ? "Emerald Spring (Light)" : "Deep Pine (Dark)", subtitle: "Exclusive #135E4B emerald craft", icon: appState.profile.colorTheme == .lightEmerald ? .sunLight : .moonDark) {
                            Toggle("", isOn: Binding(
                                get: { appState.profile.colorTheme == .deepPineDark },
                                set: { appState.profile.colorTheme = $0 ? .deepPineDark : .lightEmerald }
                            ))
                            .labelsHidden()
                            .tint(EmeraldPalette.vibrant)
                        }

                        AccentRailRow(railColor: theme.deep, eyebrow: "LANGUAGE", title: appState.appLanguage.displayName, subtitle: "Includes full Arabic RTL support", icon: .globeLang) {
                            Menu("Change") {
                                ForEach(AppLanguage.allCases) { lang in
                                    Button(lang.displayName) {
                                        appState.profile.languageCode = lang.rawValue
                                    }
                                }
                            }
                            .font(YuckTypography.proseStrong)
                            .foregroundStyle(EmeraldPalette.vibrant)
                        }

                        AccentRailRow(railColor: theme.deep, eyebrow: "AI ROAST VOICE", title: appState.profile.aiPersonality.rawValue, subtitle: "Controls Verdict tone", icon: .dietitianSpark) {
                            Menu("Change") {
                                ForEach(AIPersonality.allCases) { mood in
                                    Button(mood.rawValue) {
                                        appState.profile.aiPersonality = mood
                                    }
                                }
                            }
                            .font(YuckTypography.proseStrong)
                            .foregroundStyle(EmeraldPalette.vibrant)
                        }
                    }
                    .padding(.horizontal, 22)

                    // Blacklist Editor
                    VStack(alignment: .leading, spacing: 10) {
                        Text("PERSONAL BLACKLIST (\(appState.profile.personalBlacklist.count))")
                            .editorialEyebrow(theme.badInk)
                            .padding(.top, 24)

                        HStack {
                            TextField("Add avoided ingredient...", text: $newBlacklistItem)
                                .font(YuckTypography.prose)
                                .padding(.vertical, 8)
                                .overlay(alignment: .bottom) { HairlineRule() }
                            Button("Add") {
                                appState.toggleBlacklistToken(newBlacklistItem)
                                newBlacklistItem = ""
                            }
                            .font(YuckTypography.proseStrong)
                            .foregroundStyle(EmeraldPalette.vibrant)
                        }

                        ForEach(appState.profile.personalBlacklist, id: \.self) { token in
                            AccentRailRow(railColor: theme.badInk, eyebrow: nil, title: token, subtitle: nil, icon: .banBlacklist) {
                                Button {
                                    appState.toggleBlacklistToken(token)
                                } label: {
                                    YuckIconView(icon: .closeCross, size: 14, color: theme.subtleInk)
                                        .frame(width: 34, height: 34)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 22)

                    // Subscription & Legal
                    VStack(alignment: .leading, spacing: 8) {
                        Text("SUBSCRIPTION & LEGAL")
                            .editorialEyebrow(theme.subtleInk)
                            .padding(.top, 24)

                        Button {
                            showPaywallSheet = true
                        } label: {
                            AccentRailRow(railColor: EmeraldPalette.vibrant, eyebrow: "MEMBERSHIP", title: appState.isPro ? "Yuck! Pro Active" : "Upgrade to Yuck! Pro", subtitle: appState.isPro ? "100% Ad-Free Unlimited Access" : "\(appState.remainingFreeScans) free scans remaining", icon: .crownWinner) {
                                YuckIconView(icon: .arrowRight, size: 15, color: EmeraldPalette.vibrant)
                            }
                        }
                        .buttonStyle(.plain)

                        Button {
                            Task {
                                let ok = await PurchaseService.shared.restorePurchases()
                                restoreStatus = ok ? "Pro membership restored ✓" : "No active subscription found."
                            }
                        } label: {
                            AccentRailRow(railColor: theme.deep, eyebrow: nil, title: appState.t("restore_purchases"), subtitle: restoreStatus) { EmptyView() }
                        }
                        .buttonStyle(.plain)

                        if let privacy = URL(string: "https://yuck-5e75e.web.app/privacy") {
                            Link(destination: privacy) {
                                AccentRailRow(railColor: theme.hairline, eyebrow: nil, title: appState.t("privacy_policy"), subtitle: "https://yuck-5e75e.web.app/privacy", icon: .lockPrivate) {
                                    YuckIconView(icon: .arrowRight, size: 14, color: theme.subtleInk)
                                }
                            }
                        }
                        if let terms = URL(string: "https://yuck-5e75e.web.app/terms") {
                            Link(destination: terms) {
                                AccentRailRow(railColor: theme.hairline, eyebrow: nil, title: appState.t("terms_of_use"), subtitle: "https://yuck-5e75e.web.app/terms") {
                                    YuckIconView(icon: .arrowRight, size: 14, color: theme.subtleInk)
                                }
                            }
                        }

                        Button {
                            appState.profile.hasCompletedOnboarding = false
                            dismiss()
                        } label: {
                            AccentRailRow(railColor: theme.hairline, eyebrow: "RECALIBRATE", title: "Replay Onboarding & Shield Setup", subtitle: nil, showHairline: false) {
                                YuckIconView(icon: .arrowRight, size: 14, color: theme.subtleInk)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 22)
                    .padding(.bottom, 32)
                }
            }
            .background(theme.canvas)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: {
                        YuckIconView(icon: .closeCross, size: 17, color: theme.ink)
                    }
                }
            }
            .sheet(isPresented: $showPaywallSheet) {
                EmeraldPaywallView(isFromOnboarding: false)
            }
        }
    }
}
