import SwiftUI

/// Minimal, crisp native iOS components for Yuck! v5.0 — Yuka-inspired pure white surfaces,
/// clean hairline dividers, traffic-light score dots, and native SF Symbols (zero AI clipart).

struct YuckDivider: View {
    @Environment(\.emeraldTheme) private var theme
    var leadingInset: CGFloat = 0

    var body: some View {
        Rectangle()
            .fill(theme.hairline.opacity(0.85))
            .frame(height: 0.75)
            .padding(.leading, leadingInset)
    }
}

struct YuckCard<Content: View>: View {
    @Environment(\.emeraldTheme) private var theme
    var background: Color? = nil
    var cornerRadius: CGFloat = 16
    var padding: CGFloat = 16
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
                .stroke(borderColor ?? theme.hairline.opacity(0.9), lineWidth: 0.75)
        }
        .shadow(color: theme.cardShadow, radius: 6, x: 0, y: 2)
    }
}

/// Crisp Yuka-style score dot + score ("● 86" or "● 86/100 · Excellent").
struct YuckScoreBadge: View {
    @Environment(\.emeraldTheme) private var theme
    let score: Int
    var showLabel: Bool = false

    var body: some View {
        let dotColor = theme.verdictColor(for: score)
        HStack(spacing: 6) {
            Circle()
                .fill(dotColor)
                .frame(width: 9, height: 9)

            Text(showLabel ? "\(score)/100" : "\(score)")
                .font(YuckTypography.dmSans(15.5, weight: .bold).monospacedDigit())
                .foregroundStyle(theme.ink)

            if showLabel {
                Text(theme.plainVerdictLabel(for: score))
                    .font(YuckTypography.caption)
                    .foregroundStyle(theme.subtleInk)
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(theme.softBand)
        .clipShape(Capsule())
    }
}

/// Clean grouped row used inside pure white cards (Home recent scans, Verdict, Settings).
struct YuckListRow<Trailing: View>: View {
    @Environment(\.emeraldTheme) private var theme
    var leadingDotColor: Color? = nil
    var icon: YuckIcon? = nil
    var sfSymbol: String? = nil
    var iconTint: Color? = nil
    let title: String
    var subtitle: String? = nil
    var showDivider: Bool = true
    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                if let sfSymbol {
                    let activeTint = iconTint ?? theme.subtleInk
                    ZStack {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(theme.softBand)
                            .frame(width: 34, height: 34)
                        Image(systemName: sfSymbol)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(activeTint)
                    }
                } else if let icon {
                    let activeTint = iconTint ?? theme.interactiveTint
                    ZStack {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(theme.softBand)
                            .frame(width: 34, height: 34)
                        YuckIconView(icon: icon, size: 16, color: activeTint)
                    }
                } else if let leadingDotColor {
                    Circle()
                        .fill(leadingDotColor)
                        .frame(width: 10, height: 10)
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
            .padding(.vertical, 11)
            .contentShape(Rectangle())

            if showDivider {
                YuckDivider(leadingInset: (sfSymbol != nil || icon != nil) ? 46 : (leadingDotColor != nil ? 26 : 0))
            }
        }
    }
}

/// Clean selectable option card (crisp SF Symbol + pure white card, zero watercolor clipart).
struct YuckChoiceCard: View {
    @Environment(\.emeraldTheme) private var theme
    let title: String
    var subtitle: String? = nil
    var artwork: String? = nil
    var sfSymbol: String? = nil
    var compact: Bool = false
    let isSelected: Bool
    var showCheckmark: Bool = true
    let action: () -> Void

    private var resolvedSymbol: String {
        if let sfSymbol { return sfSymbol }
        let key = (artwork ?? title).lowercased()
        if key.contains("skin") || key.contains("radiant") || key.contains("cosmetic") || key.contains("fragrance") {
            return "drop.fill"
        }
        if key.contains("gut") { return "leaf.fill" }
        if key.contains("family") { return "house.fill" }
        if key.contains("seed") || key.contains("oil") { return "drop.triangle.fill" }
        if key.contains("dye") || key.contains("synthetic") || key.contains("sweet") { return "exclamationmark.triangle.fill" }
        if key.contains("proc") { return "gearshape.2.fill" }
        if key.contains("endocrine") || key.contains("chemical") { return "shield.lefthalf.filled" }
        return "checkmark.seal.fill"
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: compact ? 12 : 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(isSelected ? EmeraldPalette.vibrant.opacity(0.14) : theme.softBand)
                        .frame(width: compact ? 36 : 42, height: compact ? 36 : 42)
                    Image(systemName: resolvedSymbol)
                        .font(.system(size: compact ? 16 : 18, weight: .semibold))
                        .foregroundStyle(isSelected ? EmeraldPalette.vibrant : theme.subtleInk)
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
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(isSelected ? EmeraldPalette.vibrant : theme.subtleInk)
                }
            }
            .padding(.horizontal, compact ? 14 : 16)
            .padding(.vertical, compact ? 10 : 13)
            .background(isSelected ? theme.mistBand : theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(
                        isSelected ? EmeraldPalette.vibrant : theme.hairline,
                        lineWidth: isSelected ? 1.6 : 0.75
                    )
            }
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
                .frame(width: 24, height: 24)
            Circle()
                .stroke(checked ? EmeraldPalette.vibrant : theme.hairline, lineWidth: 1.2)
                .frame(width: 24, height: 24)
            if checked {
                Image(systemName: "checkmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .scaleEffect(checked ? 1.04 : 1.0)
        .animation(YuckMotion.bouncy, value: checked)
    }
}

struct YuckPrimaryButton: View {
    let title: String
    var icon: YuckIcon? = nil
    var sfSymbol: String? = "arrow.right"
    var isDisabled: Bool = false
    var isLightOnDark: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Text(title)
                    .font(YuckTypography.ctaLabel)
                if let sfSymbol, !sfSymbol.isEmpty {
                    Image(systemName: sfSymbol)
                        .font(.system(size: 15, weight: .bold))
                } else if let icon {
                    YuckIconView(
                        icon: icon,
                        size: 17,
                        color: isLightOnDark ? EmeraldPalette.vibrant : .white
                    )
                }
            }
            .foregroundStyle(isLightOnDark ? EmeraldPalette.vibrant : Color.white)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(isLightOnDark ? Color.white : EmeraldPalette.vibrant)
            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        }
        .buttonStyle(TactilePressStyle())
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.45 : 1.0)
    }
}

/// Visual product thumbnail showing real scanned package photo when fetched,
/// falling back cleanly to crisp native SF Symbols (zero synthetic cartoon illustrations).
struct ProductThumbView: View {
    @Environment(\.emeraldTheme) private var theme

    let productName: String
    var categoryBucket: String = ""
    var isCosmetic: Bool = false
    var imageURL: String? = nil
    var size: CGFloat = 50

    private var fallbackSymbol: String {
        let bucket = categoryBucket.isEmpty || categoryBucket == "Pantry"
            ? BetterScansEngine.inferCategoryBucket(
                name: productName,
                isCosmetic: isCosmetic,
                factsCategory: isCosmetic ? .cosmetic : .food
            )
            : categoryBucket

        switch bucket {
        case "Skincare":  return "drop.fill"
        case "Haircare":  return "comb.fill"
        case "Body":      return "sparkles"
        case "Drinks":    return "cup.and.saucer.fill"
        case "Dairy":     return "mug.fill"
        case "Breakfast": return "sunrise.fill"
        case "Snacks":    return "takeoutbag.and.cup.and.straw.fill"
        default:          return isCosmetic ? "drop.fill" : "fork.knife"
        }
    }

    var body: some View {
        let radius = size * 0.24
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
                        Image(systemName: fallbackSymbol)
                            .font(.system(size: size * 0.40, weight: .medium))
                            .foregroundStyle(theme.subtleInk)
                    }
                }
            } else {
                Image(systemName: fallbackSymbol)
                    .font(.system(size: size * 0.40, weight: .medium))
                    .foregroundStyle(theme.subtleInk)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .stroke(theme.hairline.opacity(0.85), lineWidth: 0.75)
        }
    }
}

/// Yuka-signature horizontal threshold spectrum bar revealed when a user taps a nutrient row.
struct NutritionScaleBar: View {
    @Environment(\.emeraldTheme) private var theme
    let position: Double // 0.0 (good/low for negatives, low for positives) ... 1.0
    var lowLabel: String = "Low"
    var highLabel: String = "High"
    var reversedColors: Bool = false // true for Fiber/Protein where higher is greener

    var body: some View {
        let clamped = Swift.max(0.03, Swift.min(0.97, position))
        let zones: [Color] = reversedColors
            ? [EmeraldPalette.scorePoor, EmeraldPalette.scoreGood, EmeraldPalette.scoreExcellent, EmeraldPalette.scoreExcellent]
            : [EmeraldPalette.scoreExcellent, EmeraldPalette.scoreGood, EmeraldPalette.scorePoor, EmeraldPalette.scoreBad]

        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    HStack(spacing: 2) {
                        ForEach(0..<4, id: \.self) { i in
                            Rectangle()
                                .fill(zones[i])
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .frame(height: 6)
                    .clipShape(Capsule())

                    Circle()
                        .fill(theme.card)
                        .frame(width: 14, height: 14)
                        .overlay {
                            Circle()
                                .stroke(theme.ink, lineWidth: 2.5)
                        }
                        .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
                        .offset(x: Swift.max(0, geo.size.width * CGFloat(clamped) - 7))
                }
            }
            .frame(height: 14)

            HStack {
                Text(lowLabel)
                    .font(YuckTypography.nunito(11, weight: .medium))
                    .foregroundStyle(theme.subtleInk)
                Spacer()
                Text(highLabel)
                    .font(YuckTypography.nunito(11, weight: .medium))
                    .foregroundStyle(theme.subtleInk)
            }
        }
        .padding(.top, 6)
        .padding(.bottom, 4)
    }
}

struct YuckSecondaryButton: View {
    @Environment(\.emeraldTheme) private var theme
    let title: String
    var icon: YuckIcon? = nil
    var sfSymbol: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let sfSymbol {
                    Image(systemName: sfSymbol)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(theme.ink)
                } else if let icon {
                    YuckIconView(icon: icon, size: 16, color: theme.ink)
                }
                Text(title)
                    .font(YuckTypography.proseStrong)
                    .foregroundStyle(theme.ink)
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(theme.softBand)
            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        }
        .buttonStyle(TactilePressStyle())
    }
}
