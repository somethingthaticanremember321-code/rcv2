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
            .transition(.opacity.animation(.easeOut(duration: 0.16)))
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 0) {
                    LinearGradient(
                        colors: [theme.canvas.opacity(0), theme.canvas],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 14)
                    .allowsHitTesting(false)

                    FloatingTabDock(
                        activeTab: $bindable.activeTab,
                        onTapScan: { appState.openScanner(mode: .barcode) }
                    )
                    .frame(maxWidth: .infinity)
                    .background(theme.canvas.ignoresSafeArea(edges: .bottom))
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
        .sheet(isPresented: notFoundBinding, onDismiss: {
            appState.flushPendingAfterDismiss()
        }) {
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
            tabItem(.home, sfSymbol: "house.fill", label: appState.t("tab_home"))
            tabItem(.activity, sfSymbol: "clock.arrow.circlepath", label: appState.t("tab_activity"))

            // Center Scan Button
            Button {
                scanTapHaptic += 1
                onTapScan()
            } label: {
                ZStack {
                    Circle()
                        .fill(EmeraldPalette.vibrant)
                        .frame(width: 48, height: 48)
                        .shadow(color: EmeraldPalette.vibrant.opacity(0.28), radius: 8, x: 0, y: 3)

                    Image(systemName: "barcode.viewfinder")
                        .font(.system(size: 21, weight: .semibold))
                        .foregroundStyle(.white)
                }
            }
            .buttonStyle(TactilePressStyle(pressedScale: 0.92))
            .accessibilityLabel(appState.t("tab_scan"))
            .frame(width: 60)

            tabItem(.dietitian, sfSymbol: "bubble.left.and.text.bubble.right.fill", label: "Ask")
            tabItem(.settings, sfSymbol: "gearshape.fill", label: appState.t("tab_settings"))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(theme.card.opacity(theme.isDark ? 0.72 : 0.85))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(theme.hairline.opacity(0.95), lineWidth: 0.75)
                }
                .shadow(color: theme.cardShadow.opacity(1.2), radius: 14, x: 0, y: 6)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 6)
        .sensoryFeedback(.impact(weight: .light), trigger: scanTapHaptic)
    }

    private func tabItem(_ tab: YuckTab, sfSymbol: String, label: String) -> some View {
        let isSelected = activeTab == tab
        let color = isSelected ? EmeraldPalette.vibrant : theme.subtleInk

        return Button {
            withAnimation(YuckMotion.snappy) {
                activeTab = tab
            }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: sfSymbol)
                    .font(.system(size: 18, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(color)
                Text(label)
                    .font(YuckTypography.nunito(10.5, weight: isSelected ? .bold : .medium))
                    .foregroundStyle(color)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(EmeraldPalette.vibrant.opacity(theme.isDark ? 0.16 : 0.10))
                        .matchedGeometryEffect(id: "dock_active", in: tabHighlight)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
