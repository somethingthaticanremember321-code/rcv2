import SwiftUI
import AVFoundation

struct OnboardingStep5Diet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Binding var hapticTrigger: Int
    let onContinue: () -> Void
    @State private var didAdvance: Bool = false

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

                VStack(spacing: 10) {
                    ForEach(DietFramework.allCases) { diet in
                        let selected = appState.profile.diet == diet
                        YuckChoiceCard(
                            title: diet.plainTitle,
                            subtitle: diet.plainSubtitle,
                            artwork: diet.artwork,
                            isSelected: selected,
                            showCheckmark: true
                        ) {
                            guard !didAdvance else { return }
                            didAdvance = true
                            appState.profile.diet = diet
                            hapticTrigger += 1
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                                onContinue()
                                didAdvance = false
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 32)
        }
    }
}

struct OnboardingStep6Skin: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Binding var hapticTrigger: Int
    let onContinue: () -> Void
    let onSkipSkin: () -> Void
    @State private var didAdvance: Bool = false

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
                            guard !didAdvance else { return }
                            didAdvance = true
                            appState.profile.skinProfile = skin
                            hapticTrigger += 1
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                                onContinue()
                                didAdvance = false
                            }
                        }
                    }
                }

                Button("I only plan to scan food →") {
                    appState.profile.skinProfile = .balanced
                    onSkipSkin()
                }
                .font(YuckTypography.proseSmall)
                .foregroundStyle(EmeraldPalette.vibrant)
                .frame(maxWidth: .infinity)
                .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 32)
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
        let facts = demoSwapped ? DemoProducts.demoCleanSwapFacts : DemoProducts.demoPoorSnackFacts
        let verdict = ScoringEngine.scoreProduct(facts, profile: appState.profile)

        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(demoSwapped ? "Here's your cleaner swap." : "See how fast Yuck! works.")
                        .font(YuckTypography.screenTitle)
                        .foregroundStyle(theme.ink)

                    Text(demoSwapped
                         ? "One tap finds an 80+ upgrade without guesswork."
                         : "Tap below to watch a 22/100 snack become a 90/100 clean swap.")
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.subtleInk)
                }

                // Live Interactive Product Card
                YuckCard(padding: 20) {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(spacing: 16) {
                            AnimatedScoreRing(score: verdict.score, size: 90, lineWidth: 9)

                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(theme.verdictColor(for: verdict.score))
                                        .frame(width: 9, height: 9)
                                    Text(demoSwapped ? "Excellent · Clean Swap" : "Bad · Skip this")
                                        .font(YuckTypography.caption)
                                        .foregroundStyle(theme.verdictColor(for: verdict.score))
                                }
                                Text(facts.name)
                                    .font(YuckTypography.sectionHeadline)
                                    .foregroundStyle(theme.ink)
                                Text(facts.brand)
                                    .font(YuckTypography.proseSmall)
                                    .foregroundStyle(theme.subtleInk)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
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
                                        .foregroundStyle(demoCheckedOff ? EmeraldPalette.deepForest : theme.ink)
                                    Spacer()
                                }
                                .padding(14)
                                .background(demoCheckedOff ? EmeraldPalette.mintWhisper.opacity(0.38) : theme.softBand)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                            .buttonStyle(TactilePressStyle())
                        } else {
                            VStack(spacing: 0) {
                                YuckListRow(
                                    leadingDotColor: EmeraldPalette.scoreBad,
                                    title: "Artificial dyes (Red 40, Yellow 5)",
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
            .padding(.bottom, 104)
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
    let isActive: Bool
    var initialReady: Bool = false
    let onContinue: () -> Void

    @State private var isReady: Bool

    init(isActive: Bool, initialReady: Bool = false, onContinue: @escaping () -> Void) {
        self.isActive = isActive
        self.initialReady = initialReady
        self.onContinue = onContinue
        _isReady = State(initialValue: initialReady)
    }

    var body: some View {
        VStack(spacing: 22) {
            Spacer()

            if !isReady {
                VStack(spacing: 20) {
                    FloatingSpotArt(name: "art_ob_shield_calibrate", size: 150, breathing: true)
                    Text("Setting up your personal guide...")
                        .font(YuckTypography.sectionHeadline)
                        .foregroundStyle(theme.ink)
                    TypingDotsWave()
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
            } else {
                VStack(spacing: 18) {
                    FloatingSpotArt(name: "art_scan_camera_warmup", size: 164, breathing: true)

                    VStack(spacing: 8) {
                        Text("Your scanner is ready!")
                            .font(YuckTypography.screenTitle)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(theme.ink)

                        Text("Point your camera at any barcode or nutrition label to check ingredients in 1 second.")
                            .font(YuckTypography.prose)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(theme.subtleInk)
                    }

                    YuckCard(padding: 16) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Active in your guide")
                                .font(YuckTypography.caption)
                                .foregroundStyle(EmeraldPalette.vibrant)
                            Text("• Goals: \(appState.profile.primaryGoalString)")
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(theme.ink)
                            Text("• Watching: \(appState.profile.activeShields.map(\.plainTitle).prefix(3).joined(separator: ", "))")
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(theme.ink)
                            Text("• Skin profile: \(appState.profile.skinProfile.plainTitle)")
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
                    YuckPrimaryButton(title: "Allow Camera & Start Scanning", icon: .scanFrame) {
                        AVCaptureDevice.requestAccess(for: .video) { _ in
                            DispatchQueue.main.async { onContinue() }
                        }
                    }
                    YuckSecondaryButton(title: "I'll type barcodes later", action: onContinue)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }
        }
        .task(id: isActive) {
            guard isActive else { return }
            isReady = false
            try? await Task.sleep(for: .milliseconds(750))
            withAnimation(YuckMotion.gentle) {
                isReady = true
            }
        }
    }
}
