import SwiftUI

struct IngredientInspectorSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    let item: InspectableIngredient
    @State private var blacklistedNow: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text("INGREDIENT INSPECTOR")
                    .editorialEyebrow(EmeraldPalette.vibrant)
                Spacer()
                Button { dismiss() } label: {
                    YuckIconView(icon: .closeCross, size: 17, color: theme.ink)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(item.name)
                    .font(YuckTypography.editorialDisplay)
                    .foregroundStyle(theme.ink)
                if !item.subtitle.isEmpty && item.subtitle != item.name {
                    Text(item.subtitle)
                        .font(YuckTypography.metadata)
                        .foregroundStyle(theme.subtleInk)
                }
            }

            EditorialBand(background: item.riskLevel == .high ? theme.badBand : theme.softBand) {
                Text("RISK ASSESSMENT · \(riskLabel)")
                    .editorialEyebrow(item.riskLevel == .high ? theme.badInk : theme.warnInk)
                Spacer().frame(height: 8)
                Text(item.regulatoryNote)
                    .font(YuckTypography.prose)
                    .foregroundStyle(theme.ink)
            }

            let alreadyBanned = appState.profile.personalBlacklist.contains {
                $0.caseInsensitiveCompare(item.name) == .orderedSame
            } || blacklistedNow

            EditorialPrimaryButton(
                title: alreadyBanned ? "Active on Your Personal Blacklist ✓" : "Add \"\(item.name)\" to My Blacklist",
                icon: .banBlacklist,
                isDisabled: alreadyBanned
            ) {
                appState.toggleBlacklistToken(item.name)
                blacklistedNow = true
            }

            Spacer()
        }
        .padding(22)
        .background(theme.canvas.ignoresSafeArea())
        .presentationDetents([.medium])
    }

    private var riskLabel: String {
        switch item.riskLevel {
        case .high:     return "HIGH CONCERN"
        case .moderate: return "MODERATE CONCERN"
        case .limited:  return "WATCHLIST"
        case .none:     return "BENIGN"
        }
    }
}
