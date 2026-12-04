import SwiftUI
import SwiftData

@main
struct YuckApp: App {
    @State private var appState = AppState()

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            ScanRecord.self,
            UpgradeChecklistItem.self,
            ShoppingListItem.self,
            ChatMessageRecord.self,
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Could not create SwiftData ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentRouterView()
                .environment(appState)
                .environment(\.emeraldTheme, appState.themeValues)
                .environment(\.layoutDirection, appState.appLanguage.layoutDirection)
                .preferredColorScheme(appState.profile.colorTheme == .deepPineDark ? .dark : .light)
                .onAppear {
                    PurchaseService.shared.configureIfNeeded()
                    AnalyticsService.shared.configure()
                }
        }
        .modelContainer(sharedModelContainer)
    }
}

struct ContentRouterView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme

    var body: some View {
        ZStack {
            theme.canvas.ignoresSafeArea()

            if appState.profile.hasCompletedOnboarding {
                RootTabView()
                    .transition(.opacity)
            } else {
                OnboardingFlowView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: appState.profile.hasCompletedOnboarding)
    }
}
