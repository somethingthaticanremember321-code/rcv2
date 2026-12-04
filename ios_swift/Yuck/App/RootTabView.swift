import SwiftUI

struct RootTabView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme

    var body: some View {
        @Bindable var bindable = appState

        ZStack(alignment: .bottom) {
            theme.canvas.ignoresSafeArea()

            Group {
                switch appState.activeTab {
                case .home:
                    HomeCockpitView()
                case .checklist:
                    BetterScansView()
                case .pantry:
                    PantryHistoryView()
                case .dietitian:
                    DietitianChatView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.bottom, 74)

            EditorialBottomBar(
                activeTab: $bindable.activeTab,
                onTapScan: { appState.openScanner(mode: .barcode) }
            )
        }
        .fullScreenCover(isPresented: $bindable.isScannerPresented, onDismiss: {
            appState.flushPendingAfterDismiss()
        }) {
            ScannerView()
        }
        .sheet(item: $bindable.selectedVerdictRecord, onDismiss: {
            appState.flushPendingAfterDismiss()
        }) { record in
            ProductVerdictView(record: record)
        }
        .sheet(isPresented: $bindable.isPaywallPresented) {
            EmeraldPaywallView(isFromOnboarding: false)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }
}

private struct EditorialBottomBar: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Binding var activeTab: YuckTab
    let onTapScan: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HairlineRule()
            HStack(spacing: 0) {
                tabButton(.home, icon: .homeLeaf, label: appState.t("tab_home"))
                tabButton(.checklist, icon: .checklistSprout, label: appState.t("tab_checklist"))

                // Center signature botanical scan trigger
                Button(action: onTapScan) {
                    ZStack {
                        Circle()
                            .fill(EmeraldPalette.deepForest)
                            .frame(width: 56, height: 56)
                        YuckIconView(icon: .scanFrame, size: 24, color: .white, lineWidth: 2.1)
                    }
                    .offset(y: -12)
                }
                .accessibilityLabel(appState.t("tab_scan"))
                .frame(maxWidth: .infinity)

                tabButton(.pantry, icon: .pantryJar, label: appState.t("tab_pantry"))
                tabButton(.dietitian, icon: .dietitianSpark, label: appState.t("tab_dietitian"))
            }
            .frame(height: 64)
            .padding(.horizontal, 8)
            .background(theme.canvas.opacity(0.97))
        }
    }

    private func tabButton(_ tab: YuckTab, icon: YuckIcon, label: String) -> some View {
        let isSelected = activeTab == tab
        let inkColor = isSelected ? (theme.isDark ? EmeraldPalette.mintWhisper : EmeraldPalette.deepForest) : theme.subtleInk
        return Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                activeTab = tab
            }
        } label: {
            VStack(spacing: 4) {
                YuckIconView(icon: icon, size: 20, color: inkColor, lineWidth: isSelected ? 2.2 : 1.7)
                Text(label)
                    .font(YuckTypography.nunito(11, weight: isSelected ? .extraBold : .semiBold))
                    .foregroundStyle(inkColor)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Renders one of the 48 sliced editorial illustrations cleanly over mist or deep-emerald bands.
struct EditorialSpotArt: View {
    let name: String
    var size: CGFloat = 110
    var onDarkSurface: Bool = false

    var body: some View {
        Image(name)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .background(onDarkSurface ? EmeraldPalette.lightCanvas : Color.clear)
            .clipShape(Circle())
            .accessibilityHidden(true)
    }
}
