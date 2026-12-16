import SwiftUI
import SwiftData

struct OnboardingFlowView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.modelContext) private var modelContext

    @State private var stepIndex: Int
    @State private var hapticTrigger: Int = 0
    private let initialStepReady: Bool

    // Fast 2-step onboarding straight to camera (no cold paywall before Scan #1)
    private let totalSteps = 2

    init(
        initialStep: Int = 1,
        initialStepReady: Bool = true
    ) {
        _stepIndex = State(initialValue: min(max(1, initialStep), 2))
        self.initialStepReady = initialStepReady
    }

    var body: some View {
        VStack(spacing: 0) {
            OnboardingHeaderBar(
                stepIndex: stepIndex,
                totalSteps: totalSteps,
                canGoBack: stepIndex > 1,
                showSkip: stepIndex < totalSteps,
                onBack: {
                    hapticTrigger += 1
                    withAnimation(YuckMotion.snappy) {
                        stepIndex = max(1, stepIndex - 1)
                    }
                },
                onSkip: {
                    hapticTrigger += 1
                    finishOnboardingToScanner()
                }
            )

            TabView(selection: $stepIndex) {
                OnboardingStep1Welcome(
                    onContinue: advanceStep,
                    onTrySampleScan: finishOnboardingWithSample
                )
                .tag(1)

                OnboardingStep8ReadyAndCamera(
                    isActive: stepIndex == 2,
                    initialReady: initialStepReady,
                    onContinue: finishOnboardingToScanner,
                    onTrySampleScan: finishOnboardingWithSample
                )
                .tag(2)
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
                finishOnboardingToScanner()
            }
        }
    }

    private func finishOnboardingToScanner() {
        appState.profile.hasCompletedOnboarding = true
        AnalyticsService.shared.track("ob_completed", props: [
            "steps": totalSteps,
            "sample_scan": false
        ])
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(200))
            appState.openScanner(mode: .barcode)
        }
    }

    private func finishOnboardingWithSample() {
        hapticTrigger += 1
        let sampleFacts = DemoProducts.demoPoorSnackFacts
        let sampleVerdict = ScoreReconciler.reconcile(
            verdict: ScoringEngine.scoreProduct(sampleFacts, profile: appState.profile),
            facts: sampleFacts
        )
        let record = ScanRecord(
            barcode: sampleFacts.barcode ?? "0028400090896",
            productName: sampleFacts.name,
            brand: sampleFacts.brand,
            categoryBucket: "Snacks",
            isCosmetic: false,
            score: sampleVerdict.score,
            verdictRaw: sampleVerdict.verdict.rawValue,
            roast: sampleVerdict.roast ?? "",
            overview: sampleVerdict.overview,
            facts: sampleFacts,
            verdict: sampleVerdict
        )
        modelContext.insert(record)
        try? modelContext.save()

        appState.pendingVerdictRecord = record
        appState.profile.hasCompletedOnboarding = true
        AnalyticsService.shared.track("ob_completed", props: [
            "steps": totalSteps,
            "sample_scan": true
        ])
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(200))
            appState.flushPendingAfterDismiss()
        }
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
