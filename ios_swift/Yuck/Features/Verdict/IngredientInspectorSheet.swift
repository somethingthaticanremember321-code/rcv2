import SwiftUI

struct IngredientInspectorSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    let item: InspectableIngredient
    @State private var blacklistedNow: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Ingredient details")
                    .font(YuckTypography.caption)
                    .foregroundStyle(EmeraldPalette.vibrant)
                Spacer()
                Button { dismiss() } label: {
                    ZStack {
                        Circle().fill(theme.softBand).frame(width: 34, height: 34)
                        YuckIconView(icon: .closeCross, size: 14, color: theme.ink)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                    .font(YuckTypography.screenTitle)
                    .foregroundStyle(theme.ink)
                if !item.subtitle.isEmpty && item.subtitle != item.name {
                    Text(item.subtitle)
                        .font(YuckTypography.proseSmall)
                        .foregroundStyle(theme.subtleInk)
                }
            }

            YuckCard(
                background: item.riskLevel == .high ? theme.badBand : theme.softBand,
                padding: 16,
                borderColor: item.riskLevel == .high ? theme.badInk.opacity(0.35) : theme.hairline
            ) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(riskLabel)
                        .font(YuckTypography.caption)
                        .foregroundStyle(item.riskLevel == .high ? theme.badInk : theme.warnInk)
                    Text(item.regulatoryNote)
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.ink)
                }
            }

            let alreadyBanned = appState.profile.personalBlacklist.contains {
                $0.caseInsensitiveCompare(item.name) == .orderedSame
            } || blacklistedNow

            YuckPrimaryButton(
                title: alreadyBanned ? "Saved on Your Avoid List ✓" : "Always Flag \"\(item.name)\"",
                icon: .banBlacklist,
                isDisabled: alreadyBanned
            ) {
                appState.toggleBlacklistToken(item.name)
                blacklistedNow = true
            }

            Spacer()
        }
        .padding(20)
        .background(theme.canvas.ignoresSafeArea())
        .presentationDetents([.medium])
    }

    private var riskLabel: String {
        switch item.riskLevel {
        case .high:     return "High concern"
        case .moderate: return "Moderate concern"
        case .limited:  return "Worth watching"
        case .none:     return "Low concern"
        }
    }
}
