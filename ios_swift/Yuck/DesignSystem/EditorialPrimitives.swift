import SwiftUI

/// STRICT CARDLESS EDITORIAL PRIMITIVES
/// Zero bordered cards, zero drop-shadow box stacks.
/// Structure comes exclusively from full-bleed tonal bands, 1pt #CCDCDB hairlines,
/// 3pt vertical accent rails, and asymmetric typographic scale.

struct HairlineRule: View {
    @Environment(\.emeraldTheme) private var theme
    var leadingInset: CGFloat = 0

    var body: some View {
        Rectangle()
            .fill(theme.hairline)
            .frame(height: 1)
            .padding(.leading, leadingInset)
    }
}

struct EditorialBand<Content: View>: View {
    let background: Color
    var horizontalPadding: CGFloat = 22
    var verticalPadding: CGFloat = 22
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, horizontalPadding)
        .padding(.vertical, verticalPadding)
        .background(background)
    }
}

/// Hairline-separated editorial list row with a 3pt leading vertical semantic rail (never a box/card).
struct AccentRailRow<Trailing: View>: View {
    @Environment(\.emeraldTheme) private var theme
    let railColor: Color
    let eyebrow: String?
    let title: String
    let subtitle: String?
    var icon: YuckIcon? = nil
    var showHairline: Bool = true
    @ViewBuilder let trailing: () -> Trailing

    init(
        railColor: Color,
        eyebrow: String? = nil,
        title: String,
        subtitle: String? = nil,
        icon: YuckIcon? = nil,
        showHairline: Bool = true,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.railColor = railColor
        self.eyebrow = eyebrow
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.showHairline = showHairline
        self.trailing = trailing
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 14) {
                Rectangle()
                    .fill(railColor)
                    .frame(width: 3)
                    .frame(minHeight: 36)

                if let icon {
                    YuckIconView(icon: icon, size: 19, color: railColor)
                }

                VStack(alignment: .leading, spacing: 3) {
                    if let eyebrow, !eyebrow.isEmpty {
                        Text(eyebrow)
                            .editorialEyebrow(theme.subtleInk)
                    }
                    Text(title)
                        .font(YuckTypography.listTitle)
                        .foregroundStyle(theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    if let subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(YuckTypography.proseSmall)
                            .foregroundStyle(theme.subtleInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                trailing()
            }
            .padding(.vertical, 14)
            .contentShape(Rectangle())

            if showHairline {
                HairlineRule(leadingInset: 17)
            }
        }
    }
}

struct HeroScoreLedger: View {
    @Environment(\.emeraldTheme) private var theme
    let score: Int
    let eyebrow: String
    let verdictTitle: String
    let subtitle: String?
    let artworkName: String

    var body: some View {
        let semanticColor = theme.verdictColor(for: score)
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(eyebrow)
                        .editorialEyebrow(semanticColor)

                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(score)")
                            .font(YuckTypography.heroScore)
                            .monospacedDigit()
                            .foregroundStyle(theme.ink)
                            .contentTransition(.numericText())
                        Text("/100")
                            .font(YuckTypography.subheadline)
                            .monospacedDigit()
                            .foregroundStyle(theme.subtleInk)
                    }

                    Text(verdictTitle)
                        .font(YuckTypography.sectionHeadline)
                        .foregroundStyle(semanticColor)

                    if let subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(YuckTypography.proseSmall)
                            .foregroundStyle(theme.subtleInk)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(artworkName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 96, height: 96)
                    .accessibilityHidden(true)
            }

            ScoreBarLinear(score: score)
        }
    }
}

struct ScoreBarLinear: View {
    @Environment(\.emeraldTheme) private var theme
    let score: Int

    var body: some View {
        GeometryReader { geo in
            let clamped = max(0, min(100, score))
            let ratio = CGFloat(clamped) / 100.0
            ZStack(alignment: .leading) {
                Rectangle()
                    .fill(theme.hairline.opacity(0.65))
                    .frame(height: 6)
                Rectangle()
                    .fill(theme.verdictColor(for: clamped))
                    .frame(width: max(6, geo.size.width * ratio), height: 6)
                    .animation(.spring(response: 0.55, dampingFraction: 0.85), value: clamped)
            }
        }
        .frame(height: 6)
    }
}

struct EditorialPrimaryButton: View {
    let title: String
    var icon: YuckIcon? = .arrowRight
    var isDisabled: Bool = false
    var isDarkSurface: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Text(title)
                    .font(YuckTypography.ctaLabel)
                Spacer(minLength: 8)
                if let icon {
                    YuckIconView(
                        icon: icon,
                        size: 18,
                        color: isDarkSurface ? EmeraldPalette.deepForest : .white
                    )
                }
            }
            .foregroundStyle(isDarkSurface ? EmeraldPalette.deepForest : Color.white)
            .padding(.horizontal, 20)
            .frame(minHeight: 54)
            .frame(maxWidth: .infinity)
            .background(isDarkSurface ? EmeraldPalette.mintWhisper : EmeraldPalette.deepForest)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.45 : 1.0)
    }
}

struct EditorialSecondaryButton: View {
    @Environment(\.emeraldTheme) private var theme
    let title: String
    var icon: YuckIcon? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon {
                    YuckIconView(icon: icon, size: 17, color: theme.deep)
                }
                Text(title)
                    .font(YuckTypography.proseStrong)
                    .foregroundStyle(theme.ink)
            }
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .overlay(alignment: .bottom) {
                HairlineRule()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct EditorialSegmentedRail<T: Hashable>: View {
    @Environment(\.emeraldTheme) private var theme
    let options: [(value: T, label: String)]
    @Binding var selection: T

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(options.enumerated()), id: \.offset) { _, option in
                let isSelected = option.value == selection
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        selection = option.value
                    }
                } label: {
                    VStack(spacing: 10) {
                        Text(option.label)
                            .font(YuckTypography.nunito(14, weight: isSelected ? .extraBold : .semiBold))
                            .foregroundStyle(isSelected ? theme.ink : theme.subtleInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Rectangle()
                            .fill(isSelected ? EmeraldPalette.vibrant : theme.hairline)
                            .frame(height: isSelected ? 2.5 : 1)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }
}
