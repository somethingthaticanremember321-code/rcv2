import SwiftUI

struct OnboardingFlowView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme

    @State private var stepIndex: Int
    @State private var hapticTrigger: Int = 0
    private let initialStepReady: Bool

    // 8 personalized Food, Living & Cosmetic steps + Step 9 Offer Paywall
    private let totalSteps = 9

    init(
        initialStep: Int = 1,
        initialStepReady: Bool = false
    ) {
        _stepIndex = State(initialValue: initialStep)
        self.initialStepReady = initialStepReady
    }

    var body: some View {
        VStack(spacing: 0) {
            if stepIndex < totalSteps {
                OnboardingHeaderBar(
                    stepIndex: stepIndex,
                    totalSteps: totalSteps - 1,
                    canGoBack: stepIndex > 1,
                    showSkip: stepIndex < 8,
                    onBack: {
                        hapticTrigger += 1
                        withAnimation(YuckMotion.snappy) {
                            stepIndex = max(1, stepIndex - 1)
                        }
                    },
                    onSkip: {
                        hapticTrigger += 1
                        withAnimation(YuckMotion.snappy) {
                            stepIndex = totalSteps
                        }
                    }
                )
            }

            TabView(selection: $stepIndex) {
                OnboardingStep1Welcome(onContinue: advanceStep)
                    .tag(1)
                OnboardingStep2Validation(onContinue: advanceStep)
                    .tag(2)
                OnboardingStep3Goals(hapticTrigger: $hapticTrigger, onContinue: advanceStep)
                    .tag(3)
                OnboardingStepLifestyle(hapticTrigger: $hapticTrigger, onContinue: advanceStep)
                    .tag(4)
                OnboardingStep5Diet(hapticTrigger: $hapticTrigger, onContinue: advanceStep)
                    .tag(5)
                OnboardingStep6Skin(
                    hapticTrigger: $hapticTrigger,
                    onContinue: advanceStep,
                    onSkipSkin: advanceStep
                )
                .tag(6)
                OnboardingStep4Avoid(hapticTrigger: $hapticTrigger, onContinue: advanceStep)
                    .tag(7)
                OnboardingStep8ReadyAndCamera(
                    isActive: stepIndex == 8,
                    initialReady: initialStepReady,
                    onContinue: advanceStep
                )
                .tag(8)
                EmeraldPaywallView(
                    isFromOnboarding: true,
                    onDismissComplete: {
                        finishOnboardingToApp()
                    }
                )
                .tag(9)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(YuckMotion.snappy, value: stepIndex)
        }
        .background(theme.canvas.ignoresSafeArea())
        .sensoryFeedback(.selection, trigger: hapticTrigger)
        .onChange(of: stepIndex) { _, newValue in
            AnalyticsService.shared.track("ob_step_viewed", props: ["step": newValue])
        }
        .onAppear {
            AnalyticsService.shared.track("ob_step_viewed", props: ["step": 1])
        }
    }

    private func advanceStep() {
        hapticTrigger += 1
        withAnimation(YuckMotion.snappy) {
            if stepIndex < totalSteps {
                stepIndex += 1
            } else {
                finishOnboardingToApp()
            }
        }
    }

    private func finishOnboardingToApp() {
        appState.profile.hasCompletedOnboarding = true
        AnalyticsService.shared.track("ob_completed", props: [
            "goals_count": appState.profile.goals.count,
            "daily_routine": appState.profile.dailyRoutine.rawValue,
            "shopping_cadence": appState.profile.shoppingCadence.rawValue,
            "shields_count": appState.profile.activeShields.count,
            "blacklist_count": appState.profile.personalBlacklist.count
        ])
    }
}

private struct OnboardingHeaderBar: View {
    @Environment(\.emeraldTheme) private var theme
    let stepIndex: Int
    let totalSteps: Int
    let canGoBack: Bool
    var showSkip: Bool = true
    let onBack: () -> Void
    let onSkip: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            if canGoBack {
                Button(action: onBack) {
                    ZStack {
                        Circle()
                            .fill(theme.card)
                            .frame(width: 36, height: 36)
                            .overlay { Circle().stroke(theme.hairline, lineWidth: 1) }
                        YuckIconView(icon: .arrowLeft, size: 15, color: theme.ink)
                    }
                }
                .buttonStyle(TactilePressStyle())
                .accessibilityLabel("Back")
            } else {
                Color.clear.frame(width: 36, height: 36)
            }

            GeometryReader { geo in
                let fraction = CGFloat(stepIndex) / CGFloat(max(1, totalSteps))
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(theme.softBand)
                        .frame(height: 6)
                    Capsule()
                        .fill(EmeraldPalette.vibrant)
                        .frame(width: max(18, geo.size.width * fraction), height: 6)
                        .animation(YuckMotion.snappy, value: fraction)
                }
            }
            .frame(height: 6)

            if showSkip {
                Button(action: onSkip) {
                    Text("Skip")
                        .font(YuckTypography.proseSmall)
                        .foregroundStyle(theme.subtleInk)
                        .frame(width: 44, height: 36, alignment: .trailing)
                }
                .buttonStyle(.plain)
            } else {
                Color.clear.frame(width: 44, height: 36)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 6)
    }
}
