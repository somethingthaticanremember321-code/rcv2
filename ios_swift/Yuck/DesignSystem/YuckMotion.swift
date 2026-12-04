import SwiftUI

/// Solid, tactile native SwiftUI physics & motion toolkit.
enum YuckMotion {
    static let snappy = Animation.spring(response: 0.34, dampingFraction: 0.80)
    static let gentle = Animation.spring(response: 0.50, dampingFraction: 0.84)
    static let bouncy = Animation.spring(response: 0.38, dampingFraction: 0.66)
    static let ringSweep = Animation.spring(response: 0.78, dampingFraction: 0.86)
}

/// Tactile press scale button style so every card & CTA feels crisp under a thumb.
struct TactilePressStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.97

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? pressedScale : 1.0)
            .opacity(configuration.isPressed ? 0.90 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

/// Circular spring-animated score ring with live numeric counter.
struct AnimatedScoreRing: View {
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.yuckAnimationsEnabled) private var animationsEnabled

    let score: Int
    var size: CGFloat = 104
    var lineWidth: CGFloat = 9
    var trackColor: Color? = nil
    var textColor: Color? = nil
    var ringColorOverride: Color? = nil
    var showSubtitle: Bool = false

    @State private var animatedProgress: CGFloat = 0

    private var clampedScore: Int { max(0, min(100, score)) }
    private var targetProgress: CGFloat { CGFloat(clampedScore) / 100.0 }
    private var activeRingColor: Color { ringColorOverride ?? theme.verdictColor(for: clampedScore) }

    var body: some View {
        let effectiveProgress = animationsEnabled ? animatedProgress : targetProgress

        ZStack {
            Circle()
                .stroke(trackColor ?? theme.softBand, lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: max(0.02, effectiveProgress))
                .stroke(
                    activeRingColor,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))

            VStack(spacing: 0) {
                Text("\(clampedScore)")
                    .font(YuckTypography.dmSans(size * 0.34, weight: .black))
                    .monospacedDigit()
                    .foregroundStyle(textColor ?? theme.ink)
                    .contentTransition(.numericText())

                if showSubtitle {
                    Text("/ 100")
                        .font(YuckTypography.caption)
                        .foregroundStyle((textColor ?? theme.subtleInk).opacity(0.75))
                }
            }
        }
        .frame(width: size, height: size)
        .onAppear {
            if animationsEnabled {
                animatedProgress = 0
                withAnimation(YuckMotion.ringSweep) {
                    animatedProgress = targetProgress
                }
            } else {
                animatedProgress = targetProgress
            }
        }
        .onChange(of: score) { _, _ in
            if animationsEnabled {
                withAnimation(YuckMotion.ringSweep) {
                    animatedProgress = targetProgress
                }
            } else {
                animatedProgress = targetProgress
            }
        }
    }
}

/// Transparent alpha-cutout art view with gentle natural elevation — zero square/circle boxes.
struct FloatingSpotArt: View {
    let name: String
    var size: CGFloat = 110
    var breathing: Bool = false
    @Environment(\.yuckAnimationsEnabled) private var animationsEnabled
    @State private var isFloating: Bool = false

    var body: some View {
        Image(name)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .shadow(color: EmeraldPalette.deepForest.opacity(0.11), radius: 10, x: 0, y: 5)
            .offset(y: (breathing && animationsEnabled && isFloating) ? -4 : 0)
            .onAppear {
                guard breathing && animationsEnabled else { return }
                withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
                    isFloating = true
                }
            }
            .accessibilityHidden(true)
    }
}

/// Smooth matched-geometry sliding segmented capsule control.
struct SlidingSegmentControl<T: Hashable>: View {
    @Environment(\.emeraldTheme) private var theme
    let options: [(value: T, label: String)]
    @Binding var selection: T
    var darkTrack: Bool = false

    @Namespace private var pillNamespace

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(options.enumerated()), id: \.offset) { _, option in
                let isSelected = option.value == selection
                Button {
                    withAnimation(YuckMotion.snappy) {
                        selection = option.value
                    }
                } label: {
                    Text(option.label)
                        .font(YuckTypography.nunito(13.5, weight: isSelected ? .extraBold : .semiBold))
                        .foregroundStyle(
                            darkTrack
                                ? (isSelected ? EmeraldPalette.deepForest : .white.opacity(0.84))
                                : (isSelected ? theme.ink : theme.subtleInk)
                        )
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 10)
                        .frame(maxWidth: .infinity)
                        .background {
                            if isSelected {
                                Capsule()
                                    .fill(darkTrack ? Color.white : theme.card)
                                    .shadow(color: Color.black.opacity(0.08), radius: 5, y: 2)
                                    .matchedGeometryEffect(id: "segment_pill", in: pillNamespace)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(darkTrack ? Color.white.opacity(0.16) : theme.softBand)
        .clipShape(Capsule())
    }
}

/// Pulsing emerald laser & glowing corner reticle overlay inside the camera scanner.
struct PulsingScanReticle: View {
    @Environment(\.yuckAnimationsEnabled) private var animationsEnabled
    @State private var scanY: CGFloat = -0.38
    @State private var cornerPulse: Bool = false

    var body: some View {
        ZStack {
            YuckIconView(
                icon: .scanFrame,
                size: 210,
                color: EmeraldPalette.mintWhisper.opacity(cornerPulse ? 0.96 : 0.72),
                lineWidth: 2.6
            )
            .scaleEffect(cornerPulse ? 1.02 : 0.98)

            Capsule()
                .fill(
                    LinearGradient(
                        colors: [.clear, EmeraldPalette.vibrant, EmeraldPalette.mintWhisper, EmeraldPalette.vibrant, .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: 174, height: 3)
                .shadow(color: EmeraldPalette.vibrant.opacity(0.8), radius: 8)
                .offset(y: animationsEnabled ? scanY * 180 : 0)
        }
        .onAppear {
            guard animationsEnabled else { return }
            withAnimation(.easeInOut(duration: 1.7).repeatForever(autoreverses: true)) {
                scanY = 0.38
            }
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                cornerPulse = true
            }
        }
    }
}

/// Organic bouncing 3-dot indicator when the AI Dietitian is composing an answer.
struct TypingDotsWave: View {
    @Environment(\.yuckAnimationsEnabled) private var animationsEnabled
    @State private var phase: Bool = false

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(EmeraldPalette.vibrant)
                    .frame(width: 8, height: 8)
                    .offset(y: (animationsEnabled && phase) ? -4 : 2)
                    .animation(
                        .easeInOut(duration: 0.45)
                        .repeatForever(autoreverses: true)
                        .delay(Double(index) * 0.14),
                        value: phase
                    )
            }
        }
        .onAppear {
            guard animationsEnabled else { return }
            phase = true
        }
    }
}

/// Gentle staggered entrance modifier for smooth list/card presentation.
struct StaggeredEntrance: ViewModifier {
    let index: Int
    @Environment(\.yuckAnimationsEnabled) private var animationsEnabled
    @State private var shown: Bool = false

    func body(content: Content) -> some View {
        let isVisible = !animationsEnabled || shown
        content
            .opacity(isVisible ? 1 : 0)
            .offset(y: isVisible ? 0 : 12)
            .onAppear {
                guard animationsEnabled, !shown else { return }
                withAnimation(YuckMotion.gentle.delay(Double(min(index, 8)) * 0.045)) {
                    shown = true
                }
            }
    }
}

extension View {
    func staggeredEntrance(_ index: Int = 0) -> some View {
        modifier(StaggeredEntrance(index: index))
    }
}
