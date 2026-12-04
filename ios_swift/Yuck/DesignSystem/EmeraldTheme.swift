import SwiftUI

/// Emerald Spring Whisper — Exclusive color palette for Yuck! v4.0.0.
/// Exact palette tokens anchored to #135E4B, #4CB572, #A1D8B5, #CCDCDB.
enum EmeraldPalette {
    static let deepForest     = Color(hex: 0x135E4B) // Hero bands, primary ink CTA, active chrome
    static let vibrant        = Color(hex: 0x4CB572) // Botanical emerald accent, clean verdicts, active rails
    static let mintWhisper    = Color(hex: 0xA1D8B5) // Soft highlight, accents on dark bands
    static let eucalyptusMist = Color(hex: 0xCCDCDB) // Full-bleed mist band, 1pt hairline dividers

    static let lightCanvas    = Color(hex: 0xF7FAFA)
    static let lightBand      = Color(hex: 0xEDF4F3)
    static let lightInk       = Color(hex: 0x0B2E25)
    static let lightSubtleInk = Color(hex: 0x4B6860)

    static let darkCanvas     = Color(hex: 0x091E19)
    static let darkBand       = Color(hex: 0x0E2B23)
    static let darkHairline   = Color(hex: 0x1B463A)
    static let darkInk        = Color(hex: 0xEEF5F4)
    static let darkSubtleInk  = Color(hex: 0x9BBAB0)

    // Semantic editorial ink tokens
    static let badInk         = Color(hex: 0xC94A3D)
    static let badBandLight   = Color(hex: 0xFDF2F0)
    static let badBandDark    = Color(hex: 0x291513)

    static let warnInk        = Color(hex: 0xC97A2B)
    static let warnBandLight  = Color(hex: 0xFCF6EE)
    static let warnBandDark   = Color(hex: 0x261E12)
}

enum AppColorTheme: String, CaseIterable, Sendable, Codable {
    case lightEmerald
    case deepPineDark
}

struct EmeraldThemeValues: Sendable {
    let isDark: Bool

    var canvas: Color { isDark ? EmeraldPalette.darkCanvas : EmeraldPalette.lightCanvas }
    var softBand: Color { isDark ? EmeraldPalette.darkBand : EmeraldPalette.lightBand }
    var mistBand: Color { isDark ? EmeraldPalette.darkBand : EmeraldPalette.eucalyptusMist.opacity(0.45) }
    var heroBand: Color { EmeraldPalette.deepForest }
    var hairline: Color { isDark ? EmeraldPalette.darkHairline : EmeraldPalette.eucalyptusMist }

    var ink: Color { isDark ? EmeraldPalette.darkInk : EmeraldPalette.lightInk }
    var subtleInk: Color { isDark ? EmeraldPalette.darkSubtleInk : EmeraldPalette.lightSubtleInk }
    var accent: Color { EmeraldPalette.vibrant }
    var mint: Color { EmeraldPalette.mintWhisper }
    var deep: Color { EmeraldPalette.deepForest }

    var badInk: Color { EmeraldPalette.badInk }
    var badBand: Color { isDark ? EmeraldPalette.badBandDark : EmeraldPalette.badBandLight }

    var warnInk: Color { EmeraldPalette.warnInk }
    var warnBand: Color { isDark ? EmeraldPalette.warnBandDark : EmeraldPalette.warnBandLight }

    func verdictColor(for score: Int) -> Color {
        if score >= 75 { return EmeraldPalette.vibrant }
        if score >= 50 { return isDark ? EmeraldPalette.mintWhisper : EmeraldPalette.deepForest }
        if score >= 25 { return EmeraldPalette.warnInk }
        return EmeraldPalette.badInk
    }

    func verdictBand(for score: Int) -> Color {
        if score >= 75 { return isDark ? EmeraldPalette.darkBand : EmeraldPalette.eucalyptusMist.opacity(0.42) }
        if score >= 50 { return isDark ? EmeraldPalette.darkBand : EmeraldPalette.lightBand }
        if score >= 25 { return warnBand }
        return badBand
    }
}

private struct EmeraldThemeKey: EnvironmentKey {
    static let defaultValue = EmeraldThemeValues(isDark: false)
}

extension EnvironmentValues {
    var emeraldTheme: EmeraldThemeValues {
        get { self[EmeraldThemeKey.self] }
        set { self[EmeraldThemeKey.self] = newValue }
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
