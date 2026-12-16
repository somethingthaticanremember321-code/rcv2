import SwiftUI
import AVFoundation

struct OnboardingStepLifestyle: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Binding var hapticTrigger: Int
    let onContinue: () -> Void

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("How do you live & shop?")
                        .font(YuckTypography.screenTitle)
                        .foregroundStyle(theme.ink)
                    Text("This teaches our AI about your daily routine so swaps actually fit your life.")
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.subtleInk)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("YOUR DAILY LIVING & WORK")
                        .font(YuckTypography.caption)
                        .foregroundStyle(EmeraldPalette.vibrant)
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(DailyRoutine.allCases) { routine in
                            let selected = appState.profile.dailyRoutine == routine
                            lifestyleTile(
                                title: routine.plainTitle,
                                subtitle: routine.plainSubtitle,
                                sfSymbol: routine.sfSymbol,
                                isSelected: selected
                            ) {
                                withAnimation(YuckMotion.snappy) {
                                    appState.profile.dailyRoutine = routine
                                }
                                hapticTrigger += 1
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("WHO & HOW YOU SHOP")
                        .font(YuckTypography.caption)
                        .foregroundStyle(EmeraldPalette.vibrant)
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(ShoppingCadence.allCases) { cadence in
                            let selected = appState.profile.shoppingCadence == cadence
                            lifestyleTile(
                                title: cadence.plainTitle,
                                subtitle: cadence.plainSubtitle,
                                sfSymbol: cadence.sfSymbol,
                                isSelected: selected
                            ) {
                                withAnimation(YuckMotion.snappy) {
                                    appState.profile.shoppingCadence = cadence
                                }
                                hapticTrigger += 1
                            }
                        }
                    }
                }

                YuckCard(padding: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Tailor your AI Specialist for")
                            .font(YuckTypography.subheadline)
                            .foregroundStyle(theme.ink)

                        OnboardingFlowChipWrap(
                            items: UserProfile.presetLivingFocus,
                            selected: appState.profile.livingFocus,
                            minimumWidth: 135
                        ) { focus in
                            hapticTrigger += 1
                            withAnimation(YuckMotion.snappy) {
                                appState.toggleLivingFocus(focus)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 108)
        }
        .safeAreaInset(edge: .bottom) {
            OnboardingStickyCTA(title: "Continue", action: onContinue)
        }
    }

    private func lifestyleTile(
        title: String,
        subtitle: String,
        sfSymbol: String,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Image(systemName: sfSymbol)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(isSelected ? theme.interactiveTint : theme.subtleInk)
                    Spacer()
                    if isSelected {
                        YuckIconView(icon: .checkMark, size: 13, color: EmeraldPalette.vibrant)
                    }
                }
                Text(title)
                    .font(YuckTypography.nunito(13.5, weight: .bold))
                    .foregroundStyle(theme.ink)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                Text(subtitle)
                    .font(YuckTypography.nunito(11, weight: .medium))
                    .foregroundStyle(theme.subtleInk)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(10)
            .frame(maxWidth: .infinity, minHeight: 82, alignment: .topLeading)
            .background(isSelected ? theme.mistBand : theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(isSelected ? EmeraldPalette.vibrant : theme.hairline, lineWidth: isSelected ? 1.8 : 1)
            }
        }
        .buttonStyle(TactilePressStyle())
    }
}

struct OnboardingStepDietAndSkin: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Binding var hapticTrigger: Int
    let onContinue: () -> Void

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Your food & skin profile")
                        .font(YuckTypography.screenTitle)
                        .foregroundStyle(theme.ink)
                    Text("Yuck! uses both to score groceries and beauty formulas accurately.")
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.subtleInk)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("FOOD PREFERENCE")
                        .font(YuckTypography.caption)
                        .foregroundStyle(EmeraldPalette.vibrant)
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(DietFramework.allCases) { diet in
                            let selected = appState.profile.diet == diet
                            compactGridTile(
                                title: diet.plainTitle,
                                subtitle: diet.plainSubtitle,
                                icon: .appleWhole,
                                isSelected: selected
                            ) {
                                withAnimation(YuckMotion.snappy) {
                                    appState.profile.diet = diet
                                }
                                hapticTrigger += 1
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("SKIN TYPE (BEAUTY & SKINCARE)")
                        .font(YuckTypography.caption)
                        .foregroundStyle(EmeraldPalette.vibrant)
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(SkinProfile.allCases) { skin in
                            let selected = appState.profile.skinProfile == skin
                            compactGridTile(
                                title: skin.plainTitle,
                                subtitle: skin.plainSubtitle,
                                icon: .cosmeticDrop,
                                isSelected: selected
                            ) {
                                withAnimation(YuckMotion.snappy) {
                                    appState.profile.skinProfile = skin
                                }
                                hapticTrigger += 1
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 108)
        }
        .safeAreaInset(edge: .bottom) {
            OnboardingStickyCTA(title: "Continue", action: onContinue)
        }
    }

    private func compactGridTile(
        title: String,
        subtitle: String,
        icon: YuckIcon,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    YuckIconView(
                        icon: icon,
                        size: 15,
                        color: isSelected ? theme.interactiveTint : theme.subtleInk
                    )
                    Spacer()
                    if isSelected {
                        YuckIconView(icon: .checkMark, size: 13, color: EmeraldPalette.vibrant)
                    }
                }
                Text(title)
                    .font(YuckTypography.nunito(13.5, weight: .bold))
                    .foregroundStyle(theme.ink)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                Text(subtitle)
                    .font(YuckTypography.nunito(11, weight: .medium))
                    .foregroundStyle(theme.subtleInk)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(10)
            .frame(maxWidth: .infinity, minHeight: 78, alignment: .topLeading)
            .background(isSelected ? theme.mistBand : theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(isSelected ? EmeraldPalette.vibrant : theme.hairline, lineWidth: isSelected ? 1.8 : 1)
            }
        }
        .buttonStyle(TactilePressStyle())
    }
}

struct OnboardingStep5Diet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Binding var hapticTrigger: Int
    let onContinue: () -> Void

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("How do you usually eat?")
                        .font(YuckTypography.screenTitle)
                        .foregroundStyle(theme.ink)
                    Text("We'll warn you automatically if a product clashes with your food preferences.")
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.subtleInk)
                }

                VStack(spacing: 8) {
                    ForEach(DietFramework.allCases) { diet in
                        let selected = appState.profile.diet == diet
                        YuckChoiceCard(
                            title: diet.plainTitle,
                            subtitle: diet.plainSubtitle,
                            artwork: diet.artwork,
                            compact: true,
                            isSelected: selected,
                            showCheckmark: true
                        ) {
                            withAnimation(YuckMotion.snappy) {
                                appState.profile.diet = diet
                            }
                            hapticTrigger += 1
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 108)
        }
        .safeAreaInset(edge: .bottom) {
            OnboardingStickyCTA(title: "Continue", action: onContinue)
        }
    }
}

struct OnboardingStep6Skin: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Binding var hapticTrigger: Int
    let onContinue: () -> Void
    let onSkipSkin: () -> Void

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("What is your skin like?")
                        .font(YuckTypography.screenTitle)
                        .foregroundStyle(theme.ink)
                    Text("Used when you scan cleansers, moisturizers, sunscreen & body care.")
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.subtleInk)
                }

                VStack(spacing: 10) {
                    ForEach(SkinProfile.allCases) { skin in
                        let selected = appState.profile.skinProfile == skin
                        YuckChoiceCard(
                            title: skin.plainTitle,
                            subtitle: skin.plainSubtitle,
                            artwork: skin.artwork,
                            isSelected: selected,
                            showCheckmark: true
                        ) {
                            withAnimation(YuckMotion.snappy) {
                                appState.profile.skinProfile = skin
                            }
                            hapticTrigger += 1
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 130)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                LinearGradient(
                    colors: [theme.canvas.opacity(0), theme.canvas.opacity(0.96), theme.canvas],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 16)

                Button("I only plan to scan food →") {
                    appState.profile.skinProfile = .balanced
                    onSkipSkin()
                }
                .font(YuckTypography.proseSmall)
                .foregroundStyle(EmeraldPalette.vibrant)
                .padding(.bottom, 2)

                YuckPrimaryButton(title: "Continue", action: onContinue)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 14)
            }
            .background(theme.canvas)
        }
    }
}

struct OnboardingStep7AhaDemo: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Binding var demoSwapped: Bool
    @Binding var demoCheckedOff: Bool
    @Binding var hapticTrigger: Int
    let onContinue: () -> Void

    var body: some View {
        let poorVerdict = ScoringEngine.scoreProduct(DemoProducts.demoPoorSnackFacts, profile: appState.profile)
        let cleanVerdict = ScoringEngine.scoreProduct(DemoProducts.demoCleanSwapFacts, profile: appState.profile)
        let facts = demoSwapped ? DemoProducts.demoCleanSwapFacts : DemoProducts.demoPoorSnackFacts
        let verdict = demoSwapped ? cleanVerdict : poorVerdict

        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(demoSwapped ? "Here's your cleaner swap." : "See how fast Yuck! works.")
                        .font(YuckTypography.screenTitle)
                        .foregroundStyle(theme.ink)

                    Text(demoSwapped
                         ? "One tap finds a cleaner pick without guesswork."
                         : "Tap below to watch a \(poorVerdict.score)/100 snack become an \(cleanVerdict.score)/100 clean swap.")
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.subtleInk)
                }

                // Live Interactive Product Card
                YuckCard(padding: 20) {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(spacing: 14) {
                            Image(demoSwapped ? "ob_pack_chips" : "ob_pack_cereal")
                                .resizable()
                                .scaledToFit()
                                .padding(4)
                                .frame(width: 62, height: 62)
                                .background(theme.softBand)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(theme.verdictColor(for: verdict.score))
                                        .frame(width: 9, height: 9)
                                    Text(demoSwapped ? "\(theme.plainVerdictLabel(for: verdict.score)) · Clean Swap" : "\(theme.plainVerdictLabel(for: verdict.score)) · Skip this")
                                        .font(YuckTypography.caption)
                                        .foregroundStyle(theme.verdictColor(for: verdict.score))
                                }
                                Text(facts.name)
                                    .font(YuckTypography.subheadline)
                                    .foregroundStyle(theme.ink)
                                    .fixedSize(horizontal: false, vertical: true)
                                Text(facts.brand)
                                    .font(YuckTypography.proseSmall)
                                    .foregroundStyle(theme.subtleInk)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            AnimatedScoreRing(score: verdict.score, size: 64, lineWidth: 7)
                        }

                        YuckDivider()

                        if demoSwapped {
                            VStack(spacing: 0) {
                                YuckListRow(
                                    leadingDotColor: EmeraldPalette.scoreExcellent,
                                    title: "Made with 100% avocado oil",
                                    subtitle: "Zero canola, corn or soybean oil"
                                ) { EmptyView() }
                                YuckListRow(
                                    leadingDotColor: EmeraldPalette.scoreExcellent,
                                    title: "5 simple real ingredients",
                                    subtitle: "Zero artificial dyes or MSG",
                                    showDivider: false
                                ) { EmptyView() }
                            }

                            Button {
                                hapticTrigger += 1
                                withAnimation(YuckMotion.bouncy) {
                                    demoCheckedOff.toggle()
                                }
                            } label: {
                                HStack(spacing: 12) {
                                    BotanicalCheckCircle(checked: demoCheckedOff)
                                    Text(demoCheckedOff ? "Saved to Your Clean Swaps!" : "Tap to save this swap")
                                        .font(YuckTypography.proseStrong)
                                        .foregroundStyle(demoCheckedOff ? theme.interactiveTint : theme.ink)
                                    Spacer()
                                }
                                .padding(14)
                                .background(demoCheckedOff ? theme.mistBand : theme.softBand)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                            .buttonStyle(TactilePressStyle())
                        } else {
                            VStack(spacing: 0) {
                                YuckListRow(
                                    leadingDotColor: EmeraldPalette.scoreBad,
                                    title: "Artificial dyes (Red 40, Yellow 5 & 6)",
                                    subtitle: "On your personal avoid list"
                                ) { EmptyView() }
                                YuckListRow(
                                    leadingDotColor: EmeraldPalette.scoreBad,
                                    title: "Refined seed oils",
                                    subtitle: "Corn, canola & sunflower oil blend",
                                    showDivider: false
                                ) { EmptyView() }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 116)
        }
        .safeAreaInset(edge: .bottom) {
            if !demoSwapped {
                OnboardingStickyCTA(title: "Reveal Cleaner Swap") {
                    hapticTrigger += 1
                    withAnimation(YuckMotion.gentle) {
                        demoSwapped = true
                    }
                }
            } else {
                OnboardingStickyCTA(title: "Continue", action: onContinue)
            }
        }
    }
}

struct OnboardingStep8ReadyAndCamera: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.yuckAnimationsEnabled) private var animationsEnabled
    let isActive: Bool
    var initialReady: Bool = true
    let onContinue: () -> Void
    var onTrySampleScan: (() -> Void)? = nil

    @State private var isReady: Bool

    init(
        isActive: Bool,
        initialReady: Bool = true,
        onContinue: @escaping () -> Void,
        onTrySampleScan: (() -> Void)? = nil
    ) {
        self.isActive = isActive
        self.initialReady = initialReady
        self.onContinue = onContinue
        self.onTrySampleScan = onTrySampleScan
        _isReady = State(initialValue: initialReady)
    }

    var body: some View {
        VStack(spacing: 18) {
            Spacer()

            if !isReady {
                VStack(spacing: 20) {
                    ZStack {
                        Circle()
                            .fill(theme.card)
                            .frame(width: 96, height: 96)
                            .overlay { Circle().stroke(theme.hairline, lineWidth: 1) }
                        Image(systemName: "shield.checkmark.fill")
                            .font(.system(size: 40, weight: .semibold))
                            .foregroundStyle(EmeraldPalette.vibrant)
                    }
                    Text("Setting up your personal guide...")
                        .font(YuckTypography.sectionHeadline)
                        .foregroundStyle(theme.ink)
                    TypingDotsWave()
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
            } else {
                VStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(theme.card)
                            .frame(width: 96, height: 96)
                            .overlay { Circle().stroke(theme.hairline, lineWidth: 1) }
                        Image(systemName: "camera.viewfinder")
                            .font(.system(size: 40, weight: .semibold))
                            .foregroundStyle(EmeraldPalette.vibrant)
                    }

                    VStack(spacing: 8) {
                        Text("Scan your first item in 1 second")
                            .font(YuckTypography.screenTitle)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(theme.ink)

                        Text("Point at any food or skincare barcode or nutrition label — 3 free scans included, zero login.")
                            .font(YuckTypography.prose)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(theme.subtleInk)
                    }

                    YuckCard(padding: 16) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Ready in your scanner")
                                .font(YuckTypography.caption)
                                .foregroundStyle(EmeraldPalette.vibrant)
                            Text("• 3 ad-free starter scans with zero account needed")
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(theme.ink)
                            Text("• Food additives, seed oils & skincare INCI alerts active")
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(theme.ink)
                            Text("• 1-tap Back-Label OCR fallback for missing barcodes")
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(theme.ink)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            Spacer()

            if isReady {
                VStack(spacing: 10) {
                    YuckPrimaryButton(title: "Scan Your First Item", icon: .scanFrame) {
                        AVCaptureDevice.requestAccess(for: .video) { _ in
                            DispatchQueue.main.async { onContinue() }
                        }
                    }
                    if let onTrySampleScan {
                        YuckSecondaryButton(title: "Try a sample scan", action: onTrySampleScan)
                    } else {
                        YuckSecondaryButton(title: "I'll type barcodes later", action: onContinue)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }
        }
        .task(id: isActive) {
            guard isActive else { return }
            if initialReady || !animationsEnabled {
                isReady = true
                return
            }
            isReady = false
            try? await Task.sleep(for: .milliseconds(650))
            withAnimation(YuckMotion.gentle) {
                isReady = true
            }
        }
    }
}
