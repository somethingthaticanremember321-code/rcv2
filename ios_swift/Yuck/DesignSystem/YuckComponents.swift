import SwiftUI

/// Modern rounded iOS components for Yuck! v4.1 — continuous rounded surfaces,
/// clean Yuka-style score dots, gentle shadows, and tactile micro-interactions.

struct YuckDivider: View {
    @Environment(\.emeraldTheme) private var theme
    var leadingInset: CGFloat = 0

    var body: some View {
        Rectangle()
            .fill(theme.hairline)
            .frame(height: 1)
            .padding(.leading, leadingInset)
    }
}

struct YuckCard<Content: View>: View {
    @Environment(\.emeraldTheme) private var theme
    var background: Color? = nil
    var cornerRadius: CGFloat = 22
    var padding: CGFloat = 18
    var borderColor: Color? = nil
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(padding)
        .background(background ?? theme.card)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(borderColor ?? theme.hairline.opacity(0.85), lineWidth: 1)
        }
        .shadow(color: theme.cardShadow, radius: 14, x: 0, y: 5)
    }
}

/// Crisp Yuka-inspired score dot + score pill ("86/100 · Excellent").
struct YuckScoreBadge: View {
    @Environment(\.emeraldTheme) private var theme
    let score: Int
    var showLabel: Bool = false

    var body: some View {
        let dotColor = theme.verdictColor(for: score)
        HStack(spacing: 5) {
            Circle()
                .fill(dotColor)
                .frame(width: 8, height: 8)

            Text("\(score)")
                .font(YuckTypography.dmSans(16, weight: .bold).monospacedDigit())
                .foregroundStyle(theme.ink)

            if showLabel {
                Text(theme.plainVerdictLabel(for: score))
                    .font(YuckTypography.caption)
                    .foregroundStyle(theme.subtleInk)
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(theme.verdictTint(for: score))
        .clipShape(Capsule())
    }
}

/// Clean grouped rounded row used inside cards (Home recent scans, Verdict negatives/positives, Settings).
struct YuckListRow<Trailing: View>: View {
    @Environment(\.emeraldTheme) private var theme
    var leadingDotColor: Color? = nil
    var icon: YuckIcon? = nil
    var iconTint: Color? = nil
    let title: String
    var subtitle: String? = nil
    var showDivider: Bool = true
    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                if let icon {
                    let activeTint = iconTint ?? theme.interactiveTint
                    ZStack {
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(activeTint.opacity(0.14))
                            .frame(width: 36, height: 36)
                        YuckIconView(icon: icon, size: 17, color: activeTint)
                    }
                } else if let leadingDotColor {
                    Circle()
                        .fill(leadingDotColor)
                        .frame(width: 11, height: 11)
                        .padding(.horizontal, 3)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(YuckTypography.listTitle)
                        .foregroundStyle(theme.ink)
                        .fixedSize(horizontal: false, vertical: true)

                    if let subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(YuckTypography.proseSmall)
                            .foregroundStyle(theme.subtleInk)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                trailing()
            }
            .padding(.vertical, 12)
            .contentShape(Rectangle())

            if showDivider {
                YuckDivider(leadingInset: icon != nil ? 48 : (leadingDotColor != nil ? 28 : 0))
            }
        }
    }
}

/// Rounded selectable option card for calm, low-friction Onboarding steps.
struct YuckChoiceCard: View {
    @Environment(\.emeraldTheme) private var theme
    let title: String
    var subtitle: String? = nil
    var artwork: String? = nil
    var compact: Bool = false
    let isSelected: Bool
    var showCheckmark: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: compact ? 12 : 14) {
                if let artwork {
                    FloatingSpotArt(name: artwork, size: compact ? 38 : 46)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(YuckTypography.listTitle)
                        .foregroundStyle(theme.ink)
                        .multilineTextAlignment(.leading)

                    if let subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(YuckTypography.proseSmall)
                            .foregroundStyle(theme.subtleInk)
                            .multilineTextAlignment(.leading)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if showCheckmark {
                    BotanicalCheckCircle(checked: isSelected)
                } else {
                    YuckIconView(
                        icon: .arrowRight,
                        size: 16,
                        color: isSelected ? EmeraldPalette.vibrant : theme.subtleInk
                    )
                }
            }
            .padding(.horizontal, compact ? 14 : 16)
            .padding(.vertical, compact ? 10 : 14)
            .background(isSelected ? theme.mistBand : theme.card)
            .clipShape(RoundedRectangle(cornerRadius: compact ? 18 : 20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: compact ? 18 : 20, style: .continuous)
                    .stroke(
                        isSelected ? EmeraldPalette.vibrant : theme.hairline.opacity(0.9),
                        lineWidth: isSelected ? 2 : 1
                    )
            }
            .shadow(color: isSelected ? EmeraldPalette.vibrant.opacity(0.12) : theme.cardShadow, radius: 10, y: 4)
        }
        .buttonStyle(TactilePressStyle())
    }
}

struct BotanicalCheckCircle: View {
    @Environment(\.emeraldTheme) private var theme
    let checked: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(checked ? EmeraldPalette.vibrant : theme.softBand)
                .frame(width: 28, height: 28)
            Circle()
                .stroke(checked ? EmeraldPalette.vibrant : theme.hairline, lineWidth: 1.5)
                .frame(width: 28, height: 28)
            YuckIconView(
                icon: .checkMark,
                size: 13,
                color: checked ? .white : theme.subtleInk.opacity(0.45),
                lineWidth: checked ? 2.3 : 1.7
            )
        }
        .scaleEffect(checked ? 1.05 : 1.0)
        .animation(YuckMotion.bouncy, value: checked)
    }
}

struct YuckPrimaryButton: View {
    let title: String
    var icon: YuckIcon? = .arrowRight
    var isDisabled: Bool = false
    var isLightOnDark: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Text(title)
                    .font(YuckTypography.ctaLabel)
                if let icon {
                    YuckIconView(
                        icon: icon,
                        size: 18,
                        color: isLightOnDark ? EmeraldPalette.deepForest : .white
                    )
                }
            }
            .foregroundStyle(isLightOnDark ? EmeraldPalette.deepForest : Color.white)
            .padding(.horizontal, 22)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(isLightOnDark ? Color.white : EmeraldPalette.deepForest)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: EmeraldPalette.deepForest.opacity(isDisabled ? 0 : 0.22), radius: 12, x: 0, y: 6)
        }
        .buttonStyle(TactilePressStyle())
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.45 : 1.0)
    }
}

/// Visual product thumbnail showing real scanned package photo when available,
/// falling back immediately to bespoke transparent category artwork (e.g. chips, drinks, skincare).
struct ProductThumbView: View {
    @Environment(\.emeraldTheme) private var theme

    let productName: String
    var categoryBucket: String = ""
    var isCosmetic: Bool = false
    var imageURL: String? = nil
    var size: CGFloat = 50

    private var fallbackAsset: String {
        BetterScansEngine.productArtwork(
            name: productName,
            bucket: categoryBucket,
            isCosmetic: isCosmetic
        )
    }

    var body: some View {
        let radius = size * 0.28
        ZStack {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(theme.softBand)

            if let imageURL, !imageURL.isEmpty, let url = URL(string: imageURL) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let img):
                        img
                            .resizable()
                            .scaledToFill()
                    default:
                        Image(fallbackAsset)
                            .resizable()
                            .scaledToFit()
                            .padding(size * 0.08)
                    }
                }
            } else {
                Image(fallbackAsset)
                    .resizable()
                    .scaledToFit()
                    .padding(size * 0.08)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .stroke(theme.hairline.opacity(0.9), lineWidth: 1)
        }
    }
}

struct YuckSecondaryButton: View {
    @Environment(\.emeraldTheme) private var theme
    let title: String
    var icon: YuckIcon? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon {
                    YuckIconView(icon: icon, size: 17, color: theme.ink)
                }
                Text(title)
                    .font(YuckTypography.proseStrong)
                    .foregroundStyle(theme.ink)
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(theme.softBand)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(TactilePressStyle())
    }
}
