import SwiftUI
import AVFoundation
import UserNotifications

struct OnboardingStep8DemoScan: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Binding var demoSwapped: Bool
    @Binding var hapticTrigger: Int
    let onContinue: () -> Void

    var body: some View {
        let activeFacts = demoSwapped ? DemoProducts.demoCleanSwapFacts : DemoProducts.demoPoorSnackFacts
        let verdict = ScoringEngine.scoreProduct(activeFacts, profile: appState.profile)

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("LIVE SHIELD TEST · AHA MOMENT")
                        .editorialEyebrow(EmeraldPalette.vibrant)
                    Text(demoSwapped ? "Now look at the Clean Swap." : "Watch your Shield spot hidden red flags.")
                        .font(YuckTypography.editorialDisplay)
                        .foregroundStyle(theme.ink)
                }
                .padding(.horizontal, 22)

                EditorialBand(background: theme.verdictBand(for: verdict.score)) {
                    HeroScoreLedger(
                        score: verdict.score,
                        eyebrow: demoSwapped ? "CLEAN UPGRADE (+68 PTS)" : "SCANNED ITEM · \(activeFacts.brand)",
                        verdictTitle: demoSwapped ? "Excellent" : "Bad — Hard Avoid",
                        subtitle: activeFacts.name,
                        artworkName: verdict.verdict.artworkName
                    )
                }

                VStack(spacing: 0) {
                    if demoSwapped {
                        AccentRailRow(railColor: EmeraldPalette.vibrant, eyebrow: "OIL BASE", title: "100% Pure Avocado Oil", subtitle: "Zero industrial canola, corn, or soybean seed oils.", icon: .botanicalLeaf) { Text("✓").font(YuckTypography.proseStrong).foregroundStyle(EmeraldPalette.vibrant) }
                        AccentRailRow(railColor: EmeraldPalette.vibrant, eyebrow: "DYES & MSG", title: "Zero Synthetic Dyes", subtitle: "Clean cassava & chia recipe.", icon: .shieldCheck, showHairline: false) { Text("0").font(YuckTypography.tabularNumber).foregroundStyle(EmeraldPalette.vibrant) }
                    } else {
                        AccentRailRow(railColor: theme.badInk, eyebrow: "BLACKLIST HIT", title: "Red 40, Yellow 6 & Yellow 5", subtitle: "Capped automatically by your personal shield.", icon: .banBlacklist) { Text("3").font(YuckTypography.tabularNumber).foregroundStyle(theme.badInk) }
                        AccentRailRow(railColor: theme.badInk, eyebrow: "SEED OILS", title: "Canola, Corn & Sunflower Oil", subtitle: "Industrial refined oils flagged.", icon: .seedOilDrop, showHairline: false) { Text("!").font(YuckTypography.tabularNumber).foregroundStyle(theme.badInk) }
                    }
                }
                .padding(.horizontal, 22)
            }
            .padding(.top, 12)
            .padding(.bottom, 110)
        }
        .safeAreaInset(edge: .bottom) {
            if !demoSwapped {
                OnboardingStickyCTA(title: "Reveal 90/100 Clean Upgrade") {
                    hapticTrigger += 1
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                        demoSwapped = true
                    }
                }
            } else {
                OnboardingStickyCTA(title: "Try Upgrading Your Pantry", action: onContinue)
            }
        }
    }
}

struct OnboardingStep9DemoChecklist: View {
    @Environment(\.emeraldTheme) private var theme
    @Binding var demoCheckedOff: Bool
    @Binding var hapticTrigger: Int
    let onContinue: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                EditorialBand(background: EmeraldPalette.deepForest) {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("SIMULATED PANTRY GRADE")
                                .editorialEyebrow(EmeraldPalette.mintWhisper)
                            HStack(alignment: .firstTextBaseline, spacing: 12) {
                                Text(demoCheckedOff ? "A+" : "D")
                                    .font(YuckTypography.heroGrade)
                                    .foregroundStyle(.white)
                                    .contentTransition(.numericText())
                                Text(demoCheckedOff ? "+68 pts upgraded" : "Tap checkbox below")
                                    .font(YuckTypography.prose)
                                    .foregroundStyle(EmeraldPalette.mintWhisper)
                            }
                        }
                        Spacer()
                        EditorialSpotArt(name: demoCheckedOff ? "art_swap_celebration" : "art_swap_upgrade_arrow", size: 84, onDarkSurface: true)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("BETTER SCANS CHECKLIST")
                        .editorialEyebrow(EmeraldPalette.vibrant)
                    Text("Every scan below 50 builds your upgrade checklist.")
                        .font(YuckTypography.sectionHeadline)
                        .foregroundStyle(theme.ink)
                    Text("Tap to check off your first clean swap — watch your Pantry Grade climb in real time.")
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.subtleInk)
                }
                .padding(.horizontal, 22)

                Button {
                    hapticTrigger += 1
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        demoCheckedOff.toggle()
                    }
                } label: {
                    AccentRailRow(
                        railColor: demoCheckedOff ? EmeraldPalette.vibrant : theme.warnInk,
                        eyebrow: demoCheckedOff ? "UPGRADED · +68 PTS" : "NEEDS SWAP · 22 → 90",
                        title: "Siete Sea Salt Avocado Oil Chips",
                        subtitle: "Replaces Conventional Nacho Chips (Red 40 + Seed Oils)"
                    ) {
                        BotanicalCheckCircle(checked: demoCheckedOff)
                    }
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 22)
                .background(demoCheckedOff ? theme.softBand : Color.clear)
            }
            .padding(.bottom, 100)
        }
        .safeAreaInset(edge: .bottom) {
            OnboardingStickyCTA(
                title: demoCheckedOff ? "Generate My Shield Blueprint" : "Check the Swap Above to Continue",
                isDisabled: !demoCheckedOff,
                action: onContinue
            )
        }
    }
}

struct OnboardingStep10Synthesis: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    let isActive: Bool
    @Binding var progress: Double
    let onComplete: () -> Void

    var body: some View {
        VStack(spacing: 28) {
            Spacer()
            EditorialSpotArt(name: "art_ob_shield_calibrate", size: 168)

            VStack(spacing: 10) {
                Text("CALIBRATING YOUR SHIELD")
                    .editorialEyebrow(EmeraldPalette.vibrant)
                Text("Configuring \(appState.profile.activeShields.count) Toxin Shields & \(appState.profile.personalBlacklist.count) Blacklist Rules")
                    .font(YuckTypography.sectionHeadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(theme.ink)
                    .padding(.horizontal, 28)

                Text("\(Int(progress * 100))%")
                    .font(YuckTypography.tabularLarge)
                    .monospacedDigit()
                    .foregroundStyle(EmeraldPalette.vibrant)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle().fill(theme.hairline.opacity(0.6)).frame(height: 6)
                    Rectangle()
                        .fill(EmeraldPalette.vibrant)
                        .frame(width: geo.size.width * progress, height: 6)
                }
            }
            .frame(height: 6)
            .padding(.horizontal, 40)

            Spacer()
        }
        .task(id: isActive) {
            guard isActive else { return }
            progress = 0.0
            do {
                for step in 1...10 {
                    try await Task.sleep(for: .milliseconds(150))
                    withAnimation(.easeOut(duration: 0.14)) {
                        progress = Double(step) / 10.0
                    }
                }
                try await Task.sleep(for: .milliseconds(250))
                if !Task.isCancelled && isActive {
                    onComplete()
                }
            } catch {
                // Cancelled when navigating away
            }
        }
    }
}

struct OnboardingStep11Blueprint: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    let onJumpToStep: (Int) -> Void
    let onContinue: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                EditorialBand(background: theme.softBand) {
                    HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("YOUR SHIELD BLUEPRINT")
                                .editorialEyebrow(EmeraldPalette.vibrant)
                            Text("Ready for your next shop.")
                                .font(YuckTypography.editorialDisplay)
                                .foregroundStyle(theme.ink)
                        }
                        Spacer()
                        EditorialSpotArt(name: "art_ob_pantry_glow", size: 78)
                    }
                }

                VStack(spacing: 0) {
                    blueprintRow(eyebrow: "HEALTH GOALS", value: appState.profile.primaryGoalString, step: 2)
                    blueprintRow(eyebrow: "DIET LENS", value: appState.profile.diet.rawValue, step: 3)
                    blueprintRow(eyebrow: "SKIN PROFILE", value: appState.profile.skinProfile.rawValue, step: 4)
                    blueprintRow(eyebrow: "ACTIVE SHIELDS", value: "\(appState.profile.activeShields.count) enabled", step: 5)
                    blueprintRow(eyebrow: "PERSONAL BLACKLIST", value: appState.profile.personalBlacklist.isEmpty ? "None" : appState.profile.personalBlacklist.prefix(4).joined(separator: ", "), step: 6, showHairline: false)
                }
                .padding(.horizontal, 22)
            }
            .padding(.bottom, 100)
        }
        .safeAreaInset(edge: .bottom) {
            OnboardingStickyCTA(title: "Approve Shield Blueprint", action: onContinue)
        }
    }

    private func blueprintRow(eyebrow: String, value: String, step: Int, showHairline: Bool = true) -> some View {
        AccentRailRow(railColor: EmeraldPalette.vibrant, eyebrow: eyebrow, title: value, subtitle: nil, showHairline: showHairline) {
            Button("Edit") { onJumpToStep(step) }
                .font(YuckTypography.proseSmall)
                .foregroundStyle(EmeraldPalette.vibrant)
        }
    }
}

struct OnboardingStep12CameraWarmup: View {
    @Environment(\.emeraldTheme) private var theme
    let onContinue: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            EditorialSpotArt(name: "art_scan_camera_warmup", size: 170)

            VStack(spacing: 12) {
                Text("CAMERA ACCESS")
                    .editorialEyebrow(EmeraldPalette.vibrant)
                Text("Instant on-device barcode & label sight.")
                    .font(YuckTypography.editorialDisplay)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(theme.ink)
                Text("Yuck! uses your camera only while scanning products or nutrition labels. No photos are stored or shared without your action.")
                    .font(YuckTypography.prose)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(theme.subtleInk)
            }
            .padding(.horizontal, 28)

            Spacer()

            VStack(spacing: 10) {
                EditorialPrimaryButton(title: "Enable Camera Scanner") {
                    AVCaptureDevice.requestAccess(for: .video) { _ in
                        DispatchQueue.main.async { onContinue() }
                    }
                }
                EditorialSecondaryButton(title: "Enter Barcodes Manually Later", action: onContinue)
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 20)
        }
    }
}

struct OnboardingStep13NotificationWarmup: View {
    @Environment(\.emeraldTheme) private var theme
    let onContinue: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            EditorialSpotArt(name: "art_report_trend_leaf", size: 164)

            VStack(spacing: 12) {
                Text("WEEKLY PANTRY DIGEST")
                    .editorialEyebrow(EmeraldPalette.vibrant)
                Text("Never miss a cleaner shelf swap.")
                    .font(YuckTypography.editorialDisplay)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(theme.ink)
                Text("Optional gentle reminders for your weekly Pantry Grade summary and trial renewal notice.")
                    .font(YuckTypography.prose)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(theme.subtleInk)
            }
            .padding(.horizontal, 28)

            Spacer()

            VStack(spacing: 10) {
                EditorialPrimaryButton(title: "Allow Weekly Digest") {
                    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in
                        DispatchQueue.main.async { onContinue() }
                    }
                }
                EditorialSecondaryButton(title: "Not Now", action: onContinue)
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 20)
        }
    }
}
