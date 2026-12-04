import SwiftUI

/// Emerald Spring Whisper — Disciplined 90/8/2 consumer iOS color system.
/// 90% calm neutrals (#F4F7F6 canvas + pure #FFFFFF rounded surfaces),
/// 8% Deep Forest Emerald (#135E4B) primary actions & hero focal card,
/// 2% Vibrant Emerald (#4CB572) & crisp traffic-light score dots on ratings only.
enum EmeraldPalette {
    // Core Brand Palette (User Specified)
    static let deepForest     = Color(hex: 0x135E4B)
    static let vibrant        = Color(hex: 0x4CB572)
    static let mintWhisper    = Color(hex: 0xA1D8B5)
    static let eucalyptusMist = Color(hex: 0xCCDCDB)

    // Light Surfaces (Clean Yuka / Apple Health warmth)
    static let lightCanvas    = Color(hex: 0xF4F7F6)
    static let lightCard      = Color(hex: 0xFFFFFF)
    static let lightSoft      = Color(hex: 0xEBF2EF)
    static let lightMist      = Color(hex: 0xDCEBE5)
    static let lightHairline  = Color(hex: 0xE1EBE7)
    static let lightInk       = Color(hex: 0x0F261F)
    static let lightSubtleInk = Color(hex: 0x5B736B)

    // Deep Pine Dark Surfaces
    static let darkCanvas     = Color(hex: 0x081612)
    static let darkCard       = Color(hex: 0x142C24)
    static let darkSoft       = Color(hex: 0x1A382E)
    static let darkMist       = Color(hex: 0x20473B)
    static let darkHairline   = Color(hex: 0x285447)
    static let darkInk        = Color(hex: 0xF0F6F4)
    static let darkSubtleInk  = Color(hex: 0x9BBAB0)

    // Traffic-light Semantic Score Dots (used strictly on score indicators & alerts)
    static let scoreExcellent = Color(hex: 0x4CB572) // Crisp Botanical Emerald
    static let scoreGood      = Color(hex: 0x84CC16) // Fresh Olive-Lime
    static let scorePoor      = Color(hex: 0xF59E0B) // Warm Amber
    static let scoreBad       = Color(hex: 0xEF4444) // Clean Coral Red

    static let badTintLight   = Color(hex: 0xFEF2F2)
    static let badTintDark    = Color(hex: 0x2D1617)
    static let warnTintLight  = Color(hex: 0xFFFBEB)
    static let warnTintDark   = Color(hex: 0x292111)
    static let goodTintLight  = Color(hex: 0xECFDF3)
    static let goodTintDark   = Color(hex: 0x112E22)
}

enum AppColorTheme: String, CaseIterable, Sendable, Codable {
    case lightEmerald
    case deepPineDark
}

struct EmeraldThemeValues: Sendable {
    let isDark: Bool

    var canvas: Color { isDark ? EmeraldPalette.darkCanvas : EmeraldPalette.lightCanvas }
    var card: Color { isDark ? EmeraldPalette.darkCard : EmeraldPalette.lightCard }
    var softBand: Color { isDark ? EmeraldPalette.darkSoft : EmeraldPalette.lightSoft }
    var mistBand: Color { isDark ? EmeraldPalette.darkMist : EmeraldPalette.lightMist }
    var heroBand: Color { EmeraldPalette.deepForest }
    var hairline: Color { isDark ? EmeraldPalette.darkHairline : EmeraldPalette.lightHairline }

    var ink: Color { isDark ? EmeraldPalette.darkInk : EmeraldPalette.lightInk }
    var subtleInk: Color { isDark ? EmeraldPalette.darkSubtleInk : EmeraldPalette.lightSubtleInk }
    var accent: Color { EmeraldPalette.vibrant }
    var mint: Color { EmeraldPalette.mintWhisper }
    var deep: Color { EmeraldPalette.deepForest }
    var interactiveTint: Color { isDark ? EmeraldPalette.mintWhisper : EmeraldPalette.deepForest }

    var cardShadow: Color {
        isDark ? Color.black.opacity(0.28) : EmeraldPalette.deepForest.opacity(0.065)
    }

    var badInk: Color { EmeraldPalette.scoreBad }
    var badBand: Color { isDark ? EmeraldPalette.badTintDark : EmeraldPalette.badTintLight }

    var warnInk: Color { EmeraldPalette.scorePoor }
    var warnBand: Color { isDark ? EmeraldPalette.warnTintDark : EmeraldPalette.warnTintLight }

    var goodBand: Color { isDark ? EmeraldPalette.goodTintDark : EmeraldPalette.goodTintLight }

    func verdictColor(for score: Int) -> Color {
        if score >= 75 { return EmeraldPalette.scoreExcellent }
        if score >= 50 { return EmeraldPalette.scoreGood }
        if score >= 25 { return EmeraldPalette.scorePoor }
        return EmeraldPalette.scoreBad
    }

    func verdictTint(for score: Int) -> Color {
        if score >= 75 { return isDark ? EmeraldPalette.goodTintDark : EmeraldPalette.goodTintLight }
        if score >= 50 { return isDark ? EmeraldPalette.darkSoft : Color(hex: 0xF3FAE8) }
        if score >= 25 { return warnBand }
        return badBand
    }

    func plainVerdictLabel(for score: Int) -> String {
        if score >= 75 { return "Excellent" }
        if score >= 50 { return "Good" }
        if score >= 25 { return "Poor" }
        return "Bad"
    }
}

private struct EmeraldThemeKey: EnvironmentKey {
    static let defaultValue = EmeraldThemeValues(isDark: false)
}

private struct YuckAnimationsEnabledKey: EnvironmentKey {
    static let defaultValue = true
}

extension EnvironmentValues {
    var emeraldTheme: EmeraldThemeValues {
        get { self[EmeraldThemeKey.self] }
        set { self[EmeraldThemeKey.self] = newValue }
    }

    var yuckAnimationsEnabled: Bool {
        get { self[YuckAnimationsEnabledKey.self] }
        set { self[YuckAnimationsEnabledKey.self] = newValue }
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}
