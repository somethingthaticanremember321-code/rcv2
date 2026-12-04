import SwiftUI

struct OnboardingStep1Welcome: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    let onContinue: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                HStack(spacing: 12) {
                    ForEach(AppLanguage.allCases) { lang in
                        let selected = appState.profile.languageCode == lang.rawValue
                        Button {
                            appState.profile.languageCode = lang.rawValue
                        } label: {
                            VStack(spacing: 4) {
                                Text(lang.shortLabel)
                                    .font(YuckTypography.actor(12))
                                    .foregroundStyle(selected ? theme.ink : theme.subtleInk)
                                Rectangle()
                                    .fill(selected ? EmeraldPalette.vibrant : .clear)
                                    .frame(height: 2)
                            }
                            .frame(minWidth: 34, minHeight: 34)
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                    Text("100% AD-FREE")
                        .editorialEyebrow(EmeraldPalette.vibrant)
                }
                .padding(.horizontal, 22)

                HStack {
                    Spacer()
                    EditorialSpotArt(name: "art_ob_welcome_botanical", size: 196)
                    Spacer()
                }
                .padding(.vertical, 4)

                EditorialBand(background: theme.softBand) {
                    Text(appState.t("ob_welcome_eyebrow"))
                        .editorialEyebrow(EmeraldPalette.vibrant)
                    Spacer().frame(height: 10)
                    Text(appState.t("ob_welcome_title"))
                        .font(YuckTypography.editorialDisplay)
                        .foregroundStyle(theme.ink)
                    Spacer().frame(height: 12)
                    Text("Instant barcode & back-label decoding for food, seed oils, food dyes, and skincare INCI — paired with a personal Better-Scans Upgrade Checklist.")
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.subtleInk)
                }

                VStack(alignment: .leading, spacing: 14) {
                    AccentRailRow(railColor: EmeraldPalette.vibrant, eyebrow: "ZERO BIAS", title: "Independent Score (0–100)", subtitle: "Nutri-Score, NOVA processing, and endocrine toxin filters.", icon: .shieldCheck) { EmptyView() }
                    AccentRailRow(railColor: theme.deep, eyebrow: "UPGRADE PATH", title: "Better-Scans Checklist", subtitle: "Every poor scan automatically pairs with an 80+ clean replacement.", icon: .checklistSprout, showHairline: false) { EmptyView() }
                }
                .padding(.horizontal, 22)
            }
            .padding(.bottom, 100)
        }
        .safeAreaInset(edge: .bottom) {
            OnboardingStickyCTA(title: appState.t("ob_welcome_cta"), action: onContinue)
        }
    }
}

struct OnboardingStep2Goals: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Binding var hapticTrigger: Int
    let onContinue: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("PERSONALIZATION · 01")
                        .editorialEyebrow(EmeraldPalette.vibrant)
                    Text("What matters most in your basket?")
                        .font(YuckTypography.editorialDisplay)
                        .foregroundStyle(theme.ink)
                    Text("Select one or more priorities to calibrate ingredient weighting.")
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.subtleInk)
                }
                .padding(.horizontal, 22)

                VStack(spacing: 0) {
                    ForEach(HealthGoal.allCases) { goal in
                        let isSelected = appState.profile.goals.contains(goal)
                        Button {
                            hapticTrigger += 1
                            if isSelected {
                                if appState.profile.goals.count > 1 {
                                    appState.profile.goals.removeAll { $0 == goal }
                                }
                            } else {
                                appState.profile.goals.append(goal)
                            }
                        } label: {
                            AccentRailRow(
                                railColor: isSelected ? EmeraldPalette.vibrant : theme.hairline,
                                eyebrow: nil,
                                title: goal.rawValue,
                                subtitle: nil
                            ) {
                                HStack(spacing: 12) {
                                    EditorialSpotArt(name: goal.artwork, size: 42)
                                    BotanicalCheckCircle(checked: isSelected)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 22)
                        .background(isSelected ? theme.softBand : Color.clear)
                    }
                }
            }
            .padding(.top, 14)
            .padding(.bottom, 100)
        }
        .safeAreaInset(edge: .bottom) {
            OnboardingStickyCTA(
                title: "Continue (\(appState.profile.goals.count) selected)",
                isDisabled: appState.profile.goals.isEmpty,
                action: onContinue
            )
        }
    }
}

struct OnboardingStep3Diet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Binding var hapticTrigger: Int
    let onContinue: () -> Void
    @State private var didAdvance: Bool = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("DIETARY LENS · 02")
                        .editorialEyebrow(EmeraldPalette.vibrant)
                    Text("How do you prefer to eat?")
                        .font(YuckTypography.editorialDisplay)
                        .foregroundStyle(theme.ink)
                    Text("Tap a framework — Yuck will flag hidden conflicts automatically.")
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.subtleInk)
                }
                .padding(.horizontal, 22)

                VStack(spacing: 0) {
                    ForEach(DietFramework.allCases) { diet in
                        let selected = appState.profile.diet == diet
                        Button {
                            guard !didAdvance else { return }
                            didAdvance = true
                            appState.profile.diet = diet
                            hapticTrigger += 1
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                                onContinue()
                                didAdvance = false
                            }
                        } label: {
                            AccentRailRow(
                                railColor: selected ? EmeraldPalette.vibrant : theme.hairline,
                                eyebrow: nil,
                                title: diet.rawValue,
                                subtitle: nil
                            ) {
                                HStack(spacing: 12) {
                                    EditorialSpotArt(name: diet.artwork, size: 44)
                                    YuckIconView(icon: .arrowRight, size: 16, color: selected ? EmeraldPalette.vibrant : theme.subtleInk)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 22)
                        .background(selected ? theme.softBand : Color.clear)
                    }
                }
            }
            .padding(.top, 14)
            .padding(.bottom, 40)
        }
    }
}

struct OnboardingStep4Skin: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Binding var hapticTrigger: Int
    let onContinue: () -> Void
    @State private var didAdvance: Bool = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("SKINCARE LENS · 03")
                        .editorialEyebrow(EmeraldPalette.vibrant)
                    Text("What is your skin profile?")
                        .font(YuckTypography.editorialDisplay)
                        .foregroundStyle(theme.ink)
                    Text("We adapt pore-clogging, fragrance, and barrier ratings when you scan skincare.")
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.subtleInk)
                }
                .padding(.horizontal, 22)

                VStack(spacing: 0) {
                    ForEach(SkinProfile.allCases) { skin in
                        let selected = appState.profile.skinProfile == skin
                        Button {
                            guard !didAdvance else { return }
                            didAdvance = true
                            appState.profile.skinProfile = skin
                            hapticTrigger += 1
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                                onContinue()
                                didAdvance = false
                            }
                        } label: {
                            AccentRailRow(
                                railColor: selected ? EmeraldPalette.vibrant : theme.hairline,
                                eyebrow: nil,
                                title: skin.rawValue,
                                subtitle: nil
                            ) {
                                HStack(spacing: 12) {
                                    EditorialSpotArt(name: skin.artwork, size: 44)
                                    YuckIconView(icon: .arrowRight, size: 16, color: selected ? EmeraldPalette.vibrant : theme.subtleInk)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 22)
                        .background(selected ? theme.softBand : Color.clear)
                    }
                }
            }
            .padding(.top, 14)
            .padding(.bottom, 40)
        }
    }
}

struct OnboardingStep5Shields: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Binding var hapticTrigger: Int
    let onContinue: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("TOXIN SHIELD · 04")
                        .editorialEyebrow(EmeraldPalette.vibrant)
                    Text("Which ingredients do you avoid?")
                        .font(YuckTypography.editorialDisplay)
                        .foregroundStyle(theme.ink)
                    Text("Active shields tighten score caps and spotlight hidden offenders.")
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.subtleInk)
                }
                .padding(.horizontal, 22)

                VStack(spacing: 0) {
                    ForEach(ToxinShield.allCases) { shield in
                        let active = appState.profile.activeShields.contains(shield)
                        Button {
                            hapticTrigger += 1
                            if active {
                                appState.profile.activeShields.removeAll { $0 == shield }
                            } else {
                                appState.profile.activeShields.append(shield)
                            }
                        } label: {
                            AccentRailRow(
                                railColor: active ? EmeraldPalette.vibrant : theme.hairline,
                                eyebrow: active ? "SHIELD ACTIVE" : "OPTIONAL",
                                title: shield.rawValue,
                                subtitle: nil
                            ) {
                                HStack(spacing: 12) {
                                    EditorialSpotArt(name: shield.artwork, size: 44)
                                    BotanicalCheckCircle(checked: active)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 22)
                        .background(active ? theme.softBand : Color.clear)
                    }
                }
            }
            .padding(.top, 14)
            .padding(.bottom, 100)
        }
        .safeAreaInset(edge: .bottom) {
            OnboardingStickyCTA(title: "Lock Toxin Shields", action: onContinue)
        }
    }
}

struct OnboardingStep6Blacklist: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Binding var hapticTrigger: Int
    @State private var customText: String = ""
    let onContinue: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("ZERO TOLERANCE · 05")
                        .editorialEyebrow(EmeraldPalette.vibrant)
                    Text("Personal Blacklist")
                        .font(YuckTypography.editorialDisplay)
                        .foregroundStyle(theme.ink)
                    Text("Any item containing a blacklisted ingredient triggers a high-priority top alert.")
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.subtleInk)
                }
                .padding(.horizontal, 22)

                HStack(spacing: 12) {
                    TextField("Add custom ingredient (e.g. Soy, BHT)...", text: $customText)
                        .font(YuckTypography.prose)
                        .padding(.vertical, 10)
                        .overlay(alignment: .bottom) { HairlineRule() }
                    Button("Add") {
                        let clean = customText.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !clean.isEmpty {
                            appState.toggleBlacklistToken(clean)
                            customText = ""
                            hapticTrigger += 1
                        }
                    }
                    .font(YuckTypography.proseStrong)
                    .foregroundStyle(EmeraldPalette.vibrant)
                }
                .padding(.horizontal, 22)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 125), spacing: 10)], spacing: 10) {
                    ForEach(UserProfile.presetBlacklistTokens, id: \.self) { token in
                        let banned = appState.profile.personalBlacklist.contains { $0.caseInsensitiveCompare(token) == .orderedSame }
                        Button {
                            appState.toggleBlacklistToken(token)
                            hapticTrigger += 1
                        } label: {
                            HStack(spacing: 6) {
                                YuckIconView(icon: banned ? .banBlacklist : .plusAdd, size: 13, color: banned ? .white : theme.subtleInk)
                                Text(token)
                                    .font(YuckTypography.nunito(13, weight: banned ? .bold : .semiBold))
                                    .lineLimit(1)
                            }
                            .foregroundStyle(banned ? .white : theme.ink)
                            .padding(.horizontal, 12)
                            .frame(maxWidth: .infinity, minHeight: 38)
                            .background(banned ? EmeraldPalette.deepForest : theme.softBand)
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 22)
            }
            .padding(.top, 14)
            .padding(.bottom, 100)
        }
        .safeAreaInset(edge: .bottom) {
            OnboardingStickyCTA(title: "Save Blacklist (\(appState.profile.personalBlacklist.count))", action: onContinue)
        }
    }
}

struct OnboardingStep7Cadence: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Binding var hapticTrigger: Int
    let onContinue: () -> Void
    @State private var didAdvance: Bool = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Spacer()
                    EditorialSpotArt(name: "art_swap_basket_clean", size: 132)
                    Spacer()
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("HABIT RHYTHM · 06")
                        .editorialEyebrow(EmeraldPalette.vibrant)
                    Text("When do you reach for Yuck most?")
                        .font(YuckTypography.editorialDisplay)
                        .foregroundStyle(theme.ink)
                }
                .padding(.horizontal, 22)

                VStack(spacing: 0) {
                    ForEach(ShoppingCadence.allCases) { cadence in
                        let selected = appState.profile.shoppingCadence == cadence
                        Button {
                            guard !didAdvance else { return }
                            didAdvance = true
                            appState.profile.shoppingCadence = cadence
                            hapticTrigger += 1
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                                onContinue()
                                didAdvance = false
                            }
                        } label: {
                            AccentRailRow(
                                railColor: selected ? EmeraldPalette.vibrant : theme.hairline,
                                eyebrow: nil,
                                title: cadence.rawValue,
                                subtitle: nil
                            ) {
                                YuckIconView(icon: .arrowRight, size: 17, color: selected ? EmeraldPalette.vibrant : theme.subtleInk)
                            }
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 22)
                        .background(selected ? theme.softBand : Color.clear)
                    }
                }
            }
            .padding(.top, 8)
        }
    }
}

struct BotanicalCheckCircle: View {
    @Environment(\.emeraldTheme) private var theme
    let checked: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(checked ? EmeraldPalette.vibrant : .clear)
                .frame(width: 24, height: 24)
            Circle()
                .stroke(checked ? EmeraldPalette.vibrant : theme.hairline, lineWidth: 1.5)
                .frame(width: 24, height: 24)
            if checked {
                YuckIconView(icon: .checkMark, size: 12, color: .white, lineWidth: 2.2)
            }
        }
    }
}

struct OnboardingStickyCTA: View {
    @Environment(\.emeraldTheme) private var theme
    let title: String
    var isDisabled: Bool = false
    let action: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            LinearGradient(
                colors: [theme.canvas.opacity(0), theme.canvas.opacity(0.95), theme.canvas],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 18)

            EditorialPrimaryButton(title: title, isDisabled: isDisabled, action: action)
                .padding(.horizontal, 22)
                .padding(.bottom, 16)
                .background(theme.canvas)
        }
    }
}
