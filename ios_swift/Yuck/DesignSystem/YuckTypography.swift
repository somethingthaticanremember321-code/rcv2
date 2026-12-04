import SwiftUI

/// Bundled typography system matching exact PostScript names of DM Sans, Nunito, and Actor.
/// Fallback gracefully preserves Dynamic Type and weight metrics if a font fails to register.
enum YuckTypography {
    enum WeightStyle {
        case light, regular, medium, semiBold, bold, extraBold, black
    }

    static func dmSans(_ size: CGFloat, weight: WeightStyle = .regular, relativeTo textStyle: Font.TextStyle = .body) -> Font {
        let psName: String
        switch weight {
        case .light:     psName = "DMSans-Light"
        case .regular:   psName = "DMSans-Regular"
        case .medium:    psName = "DMSans-Medium"
        case .semiBold:  psName = "DMSans-SemiBold"
        case .bold:      psName = "DMSans-Bold"
        case .extraBold: psName = "DMSans-ExtraBold"
        case .black:     psName = "DMSans-Black"
        }
        return .custom(psName, size: size, relativeTo: textStyle)
    }

    static func nunito(_ size: CGFloat, weight: WeightStyle = .regular, relativeTo textStyle: Font.TextStyle = .body) -> Font {
        let psName: String
        switch weight {
        case .light, .regular: psName = "Nunito-Regular"
        case .medium:          psName = "Nunito-Medium"
        case .semiBold:        psName = "Nunito-SemiBold"
        case .bold:            psName = "Nunito-Bold"
        case .extraBold, .black: psName = "Nunito-ExtraBold"
        }
        return .custom(psName, size: size, relativeTo: textStyle)
    }

    static func actor(_ size: CGFloat, relativeTo textStyle: Font.TextStyle = .caption) -> Font {
        .custom("Actor-Regular", size: size, relativeTo: textStyle)
    }

    // MARK: - Editorial Scale Presets
    static var heroScore: Font       { dmSans(80, weight: .black, relativeTo: .largeTitle) }
    static var heroGrade: Font       { dmSans(64, weight: .black, relativeTo: .largeTitle) }
    static var editorialDisplay: Font { dmSans(34, weight: .bold, relativeTo: .title) }
    static var sectionHeadline: Font { dmSans(24, weight: .bold, relativeTo: .title2) }
    static var subheadline: Font     { dmSans(18, weight: .semiBold, relativeTo: .headline) }
    static var listTitle: Font       { dmSans(16, weight: .semiBold, relativeTo: .body) }
    static var tabularNumber: Font   { dmSans(22, weight: .bold, relativeTo: .title3).monospacedDigit() }
    static var tabularLarge: Font    { dmSans(32, weight: .extraBold, relativeTo: .title).monospacedDigit() }

    static var prose: Font           { nunito(16, weight: .regular, relativeTo: .body) }
    static var proseStrong: Font     { nunito(16, weight: .bold, relativeTo: .body) }
    static var proseSmall: Font      { nunito(14, weight: .medium, relativeTo: .callout) }
    static var ctaLabel: Font        { nunito(17, weight: .extraBold, relativeTo: .headline) }

    static var eyebrow: Font         { actor(12, relativeTo: .caption) }
    static var metadata: Font        { actor(13, relativeTo: .caption) }
}

extension View {
    /// Uppercase tracked eyebrow typography using Actor for editorial cadence.
    func editorialEyebrow(_ color: Color) -> some View {
        self
            .font(YuckTypography.eyebrow)
            .tracking(1.6)
            .textCase(.uppercase)
            .foregroundStyle(color)
    }
}
