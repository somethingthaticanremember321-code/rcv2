import SwiftUI

struct OnboardingStep1Welcome: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    let onContinue: () -> Void
    var onTrySampleScan: (() -> Void)? = nil

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 22) {
                // Compact top row: language selector + independent pill
                HStack(spacing: 6) {
                    ForEach(AppLanguage.allCases) { lang in
                        let selected = appState.profile.languageCode == lang.rawValue
                        Button {
                            withAnimation(YuckMotion.snappy) {
                                appState.profile.languageCode = lang.rawValue
                            }
                        } label: {
                            Text(lang.shortLabel)
                                .font(YuckTypography.caption)
                                .foregroundStyle(selected ? .white : theme.subtleInk)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(selected ? EmeraldPalette.vibrant : theme.card)
                                .clipShape(Capsule())
                                .overlay {
                                    Capsule().stroke(selected ? EmeraldPalette.vibrant : theme.hairline, lineWidth: 1)
                                }
                        }
                        .buttonStyle(TactilePressStyle())
                    }
                    Spacer()
                    Text("100% Ad-Free")
                        .font(YuckTypography.caption)
                        .foregroundStyle(theme.interactiveTint)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(theme.softBand)
                        .clipShape(Capsule())
                }

                // Shared Real Product Packshot Trio (Food + Clean Swaps + Skincare Parity)
                HStack(spacing: 12) {
                    onboardingPackTile(imageName: "ob_pack_cereal", label: "24 · Poor", tint: EmeraldPalette.scoreBad)
                    onboardingPackTile(imageName: "ob_pack_chips", label: "92 · Clean", tint: EmeraldPalette.scoreExcellent)
                    onboardingPackTile(imageName: "ob_pack_serum", label: "78 · Good", tint: EmeraldPalette.scoreGood)
                }
                .padding(.top, 4)

                VStack(spacing: 10) {
                    Text(appState.t("ob_welcome_title"))
                        .font(YuckTypography.screenTitle)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(theme.ink)

                    Text("Scan any barcode or label for a simple 0–100 score and cleaner swaps in seconds.")
                        .font(YuckTypography.prose)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(theme.subtleInk)
                }

                YuckCard(padding: 16) {
                    VStack(spacing: 0) {
                        YuckListRow(
                            icon: .appleWhole,
                            iconTint: EmeraldPalette.vibrant,
                            title: "Food, snacks & drinks",
                            subtitle: "Spots sneaky sugars, seed oils, dyes & ultra-processed gums"
                        ) { EmptyView() }

                        YuckListRow(
                            icon: .cosmeticDrop,
                            iconTint: EmeraldPalette.vibrant,
                            title: "Cosmetics, skincare & haircare",
                            subtitle: "Catches parabens, sulfates, fragrance allergens & pore-cloggers",
                            showDivider: false
                        ) { EmptyView() }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 6)
            .padding(.bottom, 104)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 4) {
                OnboardingStickyCTA(title: appState.t("ob_welcome_cta"), action: onContinue)
                if let onTrySampleScan {
                    Button(action: onTrySampleScan) {
                        Text("Try a sample scan")
                            .font(YuckTypography.nunito(14, weight: .bold))
                            .foregroundStyle(theme.interactiveTint)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 6)
                }
            }
            .background(theme.canvas.ignoresSafeArea(edges: .bottom))
        }
    }

    private func onboardingPackTile(imageName: String, label: String, tint: Color) -> some View {
        VStack(spacing: 6) {
            Image(imageName)
                .resizable()
                .scaledToFit()
                .padding(6)
                .frame(width: 82, height: 82)
                .background(theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(theme.hairline, lineWidth: 1)
                }
                .shadow(color: theme.cardShadow, radius: 6, y: 2)

            HStack(spacing: 4) {
                Circle()
                    .fill(tint)
                    .frame(width: 6, height: 6)
                Text(label)
                    .font(YuckTypography.nunito(11, weight: .bold))
                    .foregroundStyle(theme.ink)
            }
        }
    }
}

struct OnboardingStep2Validation: View {
    @Environment(\.emeraldTheme) private var theme
    let onContinue: () -> Void
    @State private var showTruthSide: Bool = true

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("You're not imagining it")
                        .font(YuckTypography.caption)
                        .foregroundStyle(theme.interactiveTint)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(theme.softBand)
                        .clipShape(Capsule())

                    Text("Labels are made to confuse you.")
                        .font(YuckTypography.screenTitle)
                        .foregroundStyle(theme.ink)

                    Text("Brands put 'natural', 'made with real fruit', and 'clean' on the front — while hiding cheap oils, food dyes, and artificial thickeners on the back.")
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.subtleInk)
                }

                // Visual Before / After Validation Card
                YuckCard(padding: 18) {
                    VStack(alignment: .leading, spacing: 14) {
                        SlidingSegmentControl(
                            options: [(false, "What the front claims"), (true, "What's on the back")],
                            selection: $showTruthSide
                        )

                        if !showTruthSide {
                            HStack(spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(theme.softBand)
                                        .frame(width: 56, height: 56)
                                    Image(systemName: "tag.fill")
                                        .font(.system(size: 24, weight: .semibold))
                                        .foregroundStyle(EmeraldPalette.vibrant)
                                }
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("\"Baked Natural Crunch\"")
                                        .font(YuckTypography.sectionHeadline)
                                        .foregroundStyle(theme.ink)
                                    Text("Looks harmless on the shelf. Big green leaf on the bag.")
                                        .font(YuckTypography.proseSmall)
                                        .foregroundStyle(theme.subtleInk)
                                }
                            }
                            .padding(.vertical, 4)
                            .transition(.opacity.combined(with: .move(edge: .leading)))
                        } else {
                            VStack(spacing: 0) {
                                YuckListRow(
                                    leadingDotColor: EmeraldPalette.scoreBad,
                                    title: "Artificial dyes (Red 40, Yellow 5)",
                                    subtitle: "Synthetic petroleum-based food coloring"
                                ) { EmptyView() }
                                YuckListRow(
                                    leadingDotColor: EmeraldPalette.scoreBad,
                                    title: "Canola & corn oil",
                                    subtitle: "Refined industrial seed oils"
                                ) { EmptyView() }
                                YuckListRow(
                                    leadingDotColor: EmeraldPalette.scorePoor,
                                    title: "Maltodextrin & MSG",
                                    subtitle: "Ultra-processed flavor enhancers",
                                    showDivider: false
                                ) { EmptyView() }
                            }
                            .transition(.opacity.combined(with: .move(edge: .trailing)))
                        }
                    }
                }

                Text("In a few quick taps, Yuck! learns how you live & eat so you never have to squint at fine print again.")
                    .font(YuckTypography.proseSmall)
                    .foregroundStyle(theme.subtleInk)
                    .padding(.horizontal, 4)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 104)
        }
        .safeAreaInset(edge: .bottom) {
            OnboardingStickyCTA(title: "Let's Set Up Your Guide", action: onContinue)
        }
    }
}

struct OnboardingStep3Goals: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Binding var hapticTrigger: Int
    let onContinue: () -> Void

    private let primaryGoals: [HealthGoal] = HealthGoal.allCases

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("What matters most to you?")
                        .font(YuckTypography.screenTitle)
                        .foregroundStyle(theme.ink)
                    Text("Pick one or more — this tells our AI what to check first.")
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.subtleInk)
                }

                VStack(spacing: 12) {
                    ForEach(primaryGoals) { goal in
                        let selected = appState.profile.goals.contains(goal)
                        YuckChoiceCard(
                            title: goal.plainTitle,
                            subtitle: goal.plainSubtitle,
                            artwork: goal.artwork,
                            isSelected: selected
                        ) {
                            hapticTrigger += 1
                            withAnimation(YuckMotion.snappy) {
                                if selected {
                                    if appState.profile.goals.count > 1 {
                                        appState.profile.goals.removeAll { $0 == goal }
                                    }
                                } else {
                                    appState.profile.goals.append(goal)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 104)
        }
        .safeAreaInset(edge: .bottom) {
            OnboardingStickyCTA(
                title: "Continue",
                isDisabled: appState.profile.goals.isEmpty,
                action: onContinue
            )
        }
    }
}

struct OnboardingStep4Avoid: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Binding var hapticTrigger: Int
    let onContinue: () -> Void

    @State private var customToken: String = ""
    private let quickAllergens = ["Peanuts", "Milk", "Soy", "Parabens", "Fragrance", "Palm Oil"]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Anything you always avoid?")
                        .font(YuckTypography.screenTitle)
                        .foregroundStyle(theme.ink)
                    Text("We'll spotlight these right at the top whenever you scan.")
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.subtleInk)
                }

                VStack(spacing: 10) {
                    ForEach(ToxinShield.allCases) { shield in
                        let active = appState.profile.activeShields.contains(shield)
                        YuckChoiceCard(
                            title: shield.plainTitle,
                            subtitle: shield.plainSubtitle,
                            artwork: shield.artwork,
                            isSelected: active
                        ) {
                            hapticTrigger += 1
                            withAnimation(YuckMotion.snappy) {
                                if active {
                                    appState.profile.activeShields.removeAll { $0 == shield }
                                } else {
                                    appState.profile.activeShields.append(shield)
                                }
                            }
                        }
                    }
                }

                // Simple Optional Allergies & Custom Ingredients Card
                YuckCard(padding: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Allergies or personal avoid list (optional)")
                            .font(YuckTypography.subheadline)
                            .foregroundStyle(theme.ink)

                        OnboardingFlowChipWrap(items: quickAllergens, selected: appState.profile.personalBlacklist) { token in
                            hapticTrigger += 1
                            withAnimation(YuckMotion.snappy) {
                                appState.toggleBlacklistToken(token)
                            }
                        }

                        HStack(spacing: 10) {
                            TextField("Type an ingredient (e.g. Gelatin)...", text: $customToken)
                                .font(YuckTypography.proseSmall)
                                .padding(.horizontal, 12)
                                .frame(height: 40)
                                .background(theme.softBand)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                            Button("Add") {
                                let clean = customToken.trimmingCharacters(in: .whitespacesAndNewlines)
                                if !clean.isEmpty {
                                    appState.toggleBlacklistToken(clean)
                                    customToken = ""
                                    hapticTrigger += 1
                                }
                            }
                            .font(YuckTypography.proseSmall)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .frame(height: 40)
                            .background(EmeraldPalette.deepForest)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 124)
        }
        .safeAreaInset(edge: .bottom) {
            OnboardingStickyCTA(title: "Looks Good — Next", action: onContinue)
        }
    }
}

struct OnboardingFlowChipWrap: View {
    @Environment(\.emeraldTheme) private var theme
    let items: [String]
    let selected: [String]
    var minimumWidth: CGFloat = 95
    let onTap: (String) -> Void

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: minimumWidth), spacing: 8)], spacing: 8) {
            ForEach(items, id: \.self) { token in
                let isBanned = selected.contains { $0.caseInsensitiveCompare(token) == .orderedSame }
                Button {
                    onTap(token)
                } label: {
                    HStack(spacing: 5) {
                        YuckIconView(icon: isBanned ? .checkMark : .plusAdd, size: 11, color: isBanned ? .white : theme.subtleInk)
                        Text(token)
                            .font(YuckTypography.caption)
                            .lineLimit(1)
                    }
                    .foregroundStyle(isBanned ? .white : theme.ink)
                    .frame(maxWidth: .infinity, minHeight: 34)
                    .background(isBanned ? EmeraldPalette.deepForest : theme.softBand)
                    .clipShape(Capsule())
                }
                .buttonStyle(TactilePressStyle())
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
                colors: [theme.canvas.opacity(0), theme.canvas.opacity(0.96), theme.canvas],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 18)

            YuckPrimaryButton(title: title, isDisabled: isDisabled, action: action)
                .padding(.horizontal, 20)
                .padding(.bottom, 14)
                .background(theme.canvas)
        }
    }
}
