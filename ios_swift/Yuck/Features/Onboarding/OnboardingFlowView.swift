import SwiftUI

struct OnboardingFlowView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme

    @State private var stepIndex: Int = 1
    @State private var hapticTrigger: Int = 0
    @State private var demoSwapped: Bool = false
    @State private var demoCheckedOff: Bool = false
    @State private var synthesisProgress: Double = 0.0
    @State private var showOnboardingPaywall: Bool = false

    private let totalSteps = 14

    var body: some View {
        VStack(spacing: 0) {
            if stepIndex < 14 {
                OnboardingHeaderRail(
                    stepIndex: stepIndex,
                    totalSteps: totalSteps,
                    canGoBack: stepIndex > 1,
                    onBack: {
                        hapticTrigger += 1
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.86)) {
                            stepIndex = max(1, stepIndex - 1)
                        }
                    },
                    onSkip: {
                        finishOnboardingToApp()
                    }
                )
            }

            TabView(selection: $stepIndex) {
                OnboardingStep1Welcome(onContinue: advanceStep)
                    .tag(1)
                OnboardingStep2Goals(hapticTrigger: $hapticTrigger, onContinue: advanceStep)
                    .tag(2)
                OnboardingStep3Diet(hapticTrigger: $hapticTrigger, onContinue: advanceStep)
                    .tag(3)
                OnboardingStep4Skin(hapticTrigger: $hapticTrigger, onContinue: advanceStep)
                    .tag(4)
                OnboardingStep5Shields(hapticTrigger: $hapticTrigger, onContinue: advanceStep)
                    .tag(5)
                OnboardingStep6Blacklist(hapticTrigger: $hapticTrigger, onContinue: advanceStep)
                    .tag(6)
                OnboardingStep7Cadence(hapticTrigger: $hapticTrigger, onContinue: advanceStep)
                    .tag(7)
                OnboardingStep8DemoScan(
                    demoSwapped: $demoSwapped,
                    hapticTrigger: $hapticTrigger,
                    onContinue: advanceStep
                )
                .tag(8)
                OnboardingStep9DemoChecklist(
                    demoCheckedOff: $demoCheckedOff,
                    hapticTrigger: $hapticTrigger,
                    onContinue: advanceStep
                )
                .tag(9)
                OnboardingStep10Synthesis(
                    isActive: stepIndex == 10,
                    progress: $synthesisProgress,
                    onComplete: advanceStep
                )
                .tag(10)
                OnboardingStep11Blueprint(
                    onJumpToStep: { target in
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.86)) {
                            stepIndex = target
                        }
                    },
                    onContinue: advanceStep
                )
                .tag(11)
                OnboardingStep12CameraWarmup(onContinue: advanceStep)
                    .tag(12)
                OnboardingStep13NotificationWarmup(onContinue: {
                    advanceStep()
                })
                .tag(13)
                EmeraldPaywallView(
                    isFromOnboarding: true,
                    onDismissComplete: {
                        finishOnboardingToApp()
                    }
                )
                .tag(14)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.spring(response: 0.38, dampingFraction: 0.88), value: stepIndex)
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
        withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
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
            "shields_count": appState.profile.activeShields.count,
            "blacklist_count": appState.profile.personalBlacklist.count
        ])
    }
}

private struct OnboardingHeaderRail: View {
    @Environment(\.emeraldTheme) private var theme
    let stepIndex: Int
    let totalSteps: Int
    let canGoBack: Bool
    let onBack: () -> Void
    let onSkip: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                if canGoBack {
                    Button(action: onBack) {
                        YuckIconView(icon: .arrowLeft, size: 19, color: theme.ink)
                            .frame(width: 44, height: 44, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                } else {
                    Color.clear.frame(width: 44, height: 44)
                }

                Spacer()

                Text("STEP \(stepIndex) / \(totalSteps - 1)")
                    .editorialEyebrow(theme.subtleInk)

                Spacer()

                Button(action: onSkip) {
                    Text("Skip")
                        .font(YuckTypography.proseSmall)
                        .foregroundStyle(theme.subtleInk)
                        .frame(width: 44, height: 44, alignment: .trailing)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)

            GeometryReader { geo in
                let fraction = CGFloat(stepIndex) / CGFloat(totalSteps - 1)
                ZStack(alignment: .leading) {
                    Rectangle().fill(theme.hairline.opacity(0.6)).frame(height: 2)
                    Rectangle()
                        .fill(EmeraldPalette.vibrant)
                        .frame(width: geo.size.width * fraction, height: 2)
                        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: fraction)
                }
            }
            .frame(height: 2)
        }
        .padding(.top, 4)
    }
}
