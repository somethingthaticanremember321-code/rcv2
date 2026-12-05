import SwiftUI

struct RootTabView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme

    var initialActivitySegment: ActivitySegment = .history

    var body: some View {
        @Bindable var bindable = appState

        let notFoundBinding = Binding<Bool>(
            get: { appState.pendingNotFoundBarcode != nil && !appState.isScannerPresented },
            set: { if !$0 { appState.pendingNotFoundBarcode = nil } }
        )

        ZStack {
            theme.canvas.ignoresSafeArea()

            Group {
                switch appState.activeTab {
                case .home:
                    HomeCockpitView()
                case .activity:
                    ActivityView(initialSegment: initialActivitySegment)
                case .dietitian:
                    DietitianChatView()
                case .settings:
                    SettingsView(isModal: false)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transition(.opacity.animation(.easeOut(duration: 0.18)))
            .safeAreaInset(edge: .bottom, spacing: 0) {
                ZStack(alignment: .bottom) {
                    LinearGradient(
                        colors: [theme.canvas.opacity(0), theme.canvas.opacity(0.88), theme.canvas],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 92)
                    .allowsHitTesting(false)

                    FloatingTabDock(
                        activeTab: $bindable.activeTab,
                        onTapScan: { appState.openScanner(mode: .barcode) }
                    )
                }
            }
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
        .sheet(item: $bindable.pendingLabelPrompt) { prompt in
            ScanLabelPromptSheet(prompt: prompt)
                .presentationDetents([.large])
        }
        .sheet(isPresented: notFoundBinding) {
            if let code = appState.pendingNotFoundBarcode {
                NotFoundSheet(barcode: code)
                    .presentationDetents([.large])
            }
        }
        .sheet(isPresented: $bindable.isSearchSheetPresented) {
            SearchSheetView()
                .presentationDetents([.large])
        }
        .sheet(isPresented: $bindable.isCompareSheetPresented) {
            NavigationStack {
                ShelfCompareView()
                    .navigationTitle("Compare Products")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Close") { appState.isCompareSheetPresented = false }
                                .foregroundStyle(EmeraldPalette.vibrant)
                        }
                    }
            }
        }
        .sheet(isPresented: $bindable.isPaywallPresented) {
            EmeraldPaywallView(isFromOnboarding: false)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }
}

private struct FloatingTabDock: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Binding var activeTab: YuckTab
    let onTapScan: () -> Void

    @State private var scanTapHaptic: Int = 0
    @Namespace private var tabHighlight

    var body: some View {
        HStack(spacing: 4) {
            tabItem(.home, icon: .homeLeaf, label: appState.t("tab_home"))
            tabItem(.activity, icon: .pantryJar, label: appState.t("tab_activity"))

            // Center Scan Action
            Button {
                scanTapHaptic += 1
                onTapScan()
            } label: {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [EmeraldPalette.vibrant, EmeraldPalette.deepForest],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 50, height: 50)
                        .shadow(color: EmeraldPalette.deepForest.opacity(0.32), radius: 10, x: 0, y: 4)

                    YuckIconView(icon: .scanFrame, size: 22, color: .white, lineWidth: 2.2)
                }
            }
            .buttonStyle(TactilePressStyle(pressedScale: 0.92))
            .accessibilityLabel(appState.t("tab_scan"))
            .frame(width: 64)

            tabItem(.dietitian, icon: .dietitianSpark, label: appState.t("tab_dietitian"))
            tabItem(.settings, icon: .filterSliders, label: appState.t("tab_settings"))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(theme.card.opacity(theme.isDark ? 0.65 : 0.78))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(theme.hairline.opacity(0.95), lineWidth: 1)
                }
                .shadow(color: theme.cardShadow.opacity(1.5), radius: 18, x: 0, y: 8)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 6)
        .sensoryFeedback(.impact(weight: .light), trigger: scanTapHaptic)
    }

    private func tabItem(_ tab: YuckTab, icon: YuckIcon, label: String) -> some View {
        let isSelected = activeTab == tab
        let activeColor = theme.isDark ? EmeraldPalette.mintWhisper : EmeraldPalette.deepForest
        let color = isSelected ? activeColor : theme.subtleInk

        return Button {
            withAnimation(YuckMotion.snappy) {
                activeTab = tab
            }
        } label: {
            VStack(spacing: 3) {
                YuckIconView(icon: icon, size: 19, color: color, lineWidth: isSelected ? 2.2 : 1.7)
                Text(label)
                    .font(YuckTypography.nunito(10.5, weight: isSelected ? .extraBold : .semiBold))
                    .foregroundStyle(color)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: 46)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(EmeraldPalette.vibrant.opacity(theme.isDark ? 0.20 : 0.12))
                        .matchedGeometryEffect(id: "dock_active", in: tabHighlight)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
