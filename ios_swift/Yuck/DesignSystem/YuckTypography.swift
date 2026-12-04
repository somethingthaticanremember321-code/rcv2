import SwiftUI

/// Friendly consumer typography using bundled DM Sans, Nunito, and Actor.
/// Clean sentence-case hierarchy — warm, scannable, and effortless to read in a grocery aisle.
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
        case .light, .regular:   psName = "Nunito-Regular"
        case .medium:            psName = "Nunito-Medium"
        case .semiBold:          psName = "Nunito-SemiBold"
        case .bold:              psName = "Nunito-Bold"
        case .extraBold, .black: psName = "Nunito-ExtraBold"
        }
        return .custom(psName, size: size, relativeTo: textStyle)
    }

    static func actor(_ size: CGFloat, relativeTo textStyle: Font.TextStyle = .caption) -> Font {
        .custom("Actor-Regular", size: size, relativeTo: textStyle)
    }

    // MARK: - Friendly Consumer Scale Presets
    static var heroScore: Font        { dmSans(52, weight: .black, relativeTo: .largeTitle) }
    static var heroGrade: Font        { dmSans(44, weight: .black, relativeTo: .largeTitle) }
    static var screenTitle: Font      { dmSans(28, weight: .bold, relativeTo: .title) }
    static var editorialDisplay: Font { dmSans(28, weight: .bold, relativeTo: .title) }
    static var sectionHeadline: Font  { dmSans(20, weight: .bold, relativeTo: .title3) }
    static var subheadline: Font      { dmSans(17, weight: .semiBold, relativeTo: .headline) }
    static var listTitle: Font        { dmSans(16, weight: .semiBold, relativeTo: .body) }
    static var tabularNumber: Font    { dmSans(19, weight: .bold, relativeTo: .headline).monospacedDigit() }
    static var tabularLarge: Font     { dmSans(28, weight: .extraBold, relativeTo: .title2).monospacedDigit() }

    static var prose: Font            { nunito(15.5, weight: .regular, relativeTo: .body) }
    static var proseStrong: Font      { nunito(15.5, weight: .bold, relativeTo: .body) }
    static var proseSmall: Font       { nunito(13.5, weight: .medium, relativeTo: .callout) }
    static var ctaLabel: Font         { nunito(16.5, weight: .extraBold, relativeTo: .headline) }

    static var caption: Font          { nunito(12.5, weight: .semiBold, relativeTo: .caption) }
    static var eyebrow: Font          { nunito(12, weight: .bold, relativeTo: .caption) }
    static var metadata: Font         { actor(12.5, relativeTo: .caption) }
}
