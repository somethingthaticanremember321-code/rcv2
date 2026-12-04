import XCTest
import SwiftUI
import SwiftData
@testable import Yuck

@MainActor
final class ScreenSnapshotTests: XCTestCase {

    private func makeSeededContainer(empty: Bool = false) throws -> (ModelContainer, ScanRecord, ScanRecord) {
        let schema = Schema([
            ScanRecord.self,
            UpgradeChecklistItem.self,
            ShoppingListItem.self,
            ChatMessageRecord.self,
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        let ctx = container.mainContext

        let profile = UserProfile.default
        let poorFacts = DemoProducts.demoPoorSnackFacts
        let poorVerdict = ScoreReconciler.reconcile(
            verdict: ScoringEngine.scoreProduct(poorFacts, profile: profile),
            facts: poorFacts
        )
        let poorRec = ScanRecord(
            barcode: poorFacts.barcode ?? "0028400090896",
            productName: poorFacts.name,
            brand: poorFacts.brand,
            categoryBucket: "Snacks",
            isCosmetic: false,
            score: poorVerdict.score,
            verdictRaw: poorVerdict.verdict.rawValue,
            roast: "Tasty crunch packed with synthetic dyes and refined oils.",
            overview: "Uses multiple artificial food dyes (Red 40, Yellow 5, Yellow 6) alongside corn, canola, and sunflower seed oils.",
            facts: poorFacts,
            verdict: poorVerdict
        )

        let cleanFacts = DemoProducts.demoCleanSwapFacts
        let cleanVerdict = ScoreReconciler.reconcile(
            verdict: ScoringEngine.scoreProduct(cleanFacts, profile: profile),
            facts: cleanFacts
        )
        let cleanRec = ScanRecord(
            barcode: cleanFacts.barcode ?? "0850004201122",
            productName: cleanFacts.name,
            brand: cleanFacts.brand,
            categoryBucket: "Snacks",
            isCosmetic: false,
            score: cleanVerdict.score,
            verdictRaw: cleanVerdict.verdict.rawValue,
            roast: "Simple 5-ingredient cassava chips fried cleanly in avocado oil.",
            overview: "Clean whole-food ingredients with pure avocado oil, organic certification, and zero synthetic additives.",
            facts: cleanFacts,
            verdict: cleanVerdict
        )

        let cosFacts = DemoProducts.demoCosmeticFacts
        let cosVerdict = ScoreReconciler.reconcile(
            verdict: ScoringEngine.scoreProduct(cosFacts, profile: profile),
            facts: cosFacts
        )
        let cosRec = ScanRecord(
            barcode: cosFacts.barcode ?? "3606000537750",
            productName: cosFacts.name,
            brand: cosFacts.brand,
            categoryBucket: "Skincare",
            isCosmetic: true,
            score: cosVerdict.score,
            verdictRaw: cosVerdict.verdict.rawValue,
            roast: "Barrier-friendly moisturizer with ceramides and niacinamide.",
            overview: "Fragrance-free formula powered by niacinamide and ceramides to support your skin barrier.",
            facts: cosFacts,
            verdict: cosVerdict
        )

        if !empty {
            ctx.insert(poorRec)
            ctx.insert(cleanRec)
            ctx.insert(cosRec)

            let upg1 = UpgradeChecklistItem(
                poorScanId: poorRec.id,
                poorProductName: poorRec.productName,
                poorBrand: poorRec.brand,
                poorScore: poorRec.score,
                cleanSwapName: cleanRec.productName,
                cleanSwapBrand: cleanRec.brand,
                cleanSwapScore: cleanRec.score,
                swapReason: "Zero synthetic dyes, pure avocado oil.",
                categoryBucket: "Snacks"
            )
            let shop1 = ShoppingListItem(
                name: cleanRec.productName,
                brand: cleanRec.brand,
                expectedScore: cleanRec.score,
                categoryBucket: "Snacks"
            )
            let msg1 = ChatMessageRecord(role: "user", content: "What should I swap out from my recent scans?")
            let msg2 = ChatMessageRecord(
                role: "assistant",
                content: "Your Nacho Cheese Tortilla Chips scored 22/100 because of Red 40, Yellow 6, and refined seed oils. Swap to Siete Sea Salt Avocado Oil Chips (90/100) for a clean 5-ingredient crunch.",
                suggestedSwapName: "Sea Salt Tortilla Chips (Avocado Oil)",
                suggestedSwapBrand: "Siete",
                suggestedSwapScore: 90
            )
            ctx.insert(upg1)
            ctx.insert(shop1)
            ctx.insert(msg1)
            ctx.insert(msg2)
            try ctx.save()
        }

        return (container, poorRec, cleanRec)
    }

    private func renderAndSave<V: View>(
        _ rootView: V,
        fileName: String,
        appState: AppState,
        container: ModelContainer,
        isDark: Bool = false
    ) throws {
        let wrapped = rootView
            .environment(appState)
            .environment(\.emeraldTheme, EmeraldThemeValues(isDark: isDark))
            .environment(\.yuckAnimationsEnabled, false)
            .preferredColorScheme(isDark ? .dark : .light)
            .modelContainer(container)

        let frame = CGRect(x: 0, y: 0, width: 393, height: 852)
        let windowScene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        let window = windowScene.map { UIWindow(windowScene: $0) } ?? UIWindow(frame: frame)
        window.frame = frame
        let hosting = UIHostingController(rootView: wrapped)
        hosting.view.frame = frame
        window.rootViewController = hosting
        window.makeKeyAndVisible()

        hosting.view.setNeedsLayout()
        hosting.view.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.14))
        hosting.view.setNeedsLayout()
        hosting.view.layoutIfNeeded()

        let format = UIGraphicsImageRendererFormat()
        format.scale = 2.0
        let renderer = UIGraphicsImageRenderer(bounds: frame, format: format)
        let image = renderer.image { _ in
            window.drawHierarchy(in: frame, afterScreenUpdates: true)
        }

        guard let pngData = image.pngData() else {
            XCTFail("Failed to encode PNG for \(fileName)")
            return
        }

        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let folder = docs.appendingPathComponent("ui_screenshots", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let outURL = folder.appendingPathComponent(fileName)
        try pngData.write(to: outURL)

        let attachment = XCTAttachment(image: image)
        attachment.name = fileName
        attachment.lifetime = .keepAlways
        add(attachment)

        window.isHidden = true
    }

    func testCaptureAllScreenSnapshots() throws {
        let (container, poorRec, cleanRec) = try makeSeededContainer(empty: false)
        let (emptyContainer, _, _) = try makeSeededContainer(empty: true)

        let appState = AppState()
        appState.profile = .default
        appState.profile.hasCompletedOnboarding = true

        // Real full-screen OnboardingFlowView (with progress header + bottom CTA) + Paywall
        try renderAndSave(OnboardingFlowView(initialStep: 1), fileName: "01_ob_welcome.png", appState: appState, container: container)
        try renderAndSave(OnboardingFlowView(initialStep: 2), fileName: "02_ob_validation.png", appState: appState, container: container)
        try renderAndSave(OnboardingFlowView(initialStep: 3), fileName: "03_ob_goals.png", appState: appState, container: container)
        try renderAndSave(OnboardingFlowView(initialStep: 4), fileName: "04_ob_avoid.png", appState: appState, container: container)
        try renderAndSave(OnboardingFlowView(initialStep: 5), fileName: "05_ob_diet.png", appState: appState, container: container)
        try renderAndSave(OnboardingFlowView(initialStep: 6), fileName: "06_ob_skin.png", appState: appState, container: container)
        try renderAndSave(OnboardingFlowView(initialStep: 7, initialDemoSwapped: false, initialDemoCheckedOff: false), fileName: "07_ob_aha_before.png", appState: appState, container: container)
        try renderAndSave(OnboardingFlowView(initialStep: 7, initialDemoSwapped: true, initialDemoCheckedOff: true), fileName: "08_ob_aha_after.png", appState: appState, container: container)
        try renderAndSave(OnboardingFlowView(initialStep: 8, initialStep8Ready: true), fileName: "09_ob_camera_ready.png", appState: appState, container: container)
        try renderAndSave(EmeraldPaywallView(isFromOnboarding: true), fileName: "10_paywall.png", appState: appState, container: container)

        // Core App Tabs with Floating Dock
        appState.activeTab = .home
        try renderAndSave(RootTabView(), fileName: "11_home_seeded.png", appState: appState, container: container)
        try renderAndSave(RootTabView(), fileName: "12_home_empty.png", appState: appState, container: emptyContainer)

        appState.activeTab = .checklist
        try renderAndSave(RootTabView(), fileName: "13_better_swaps.png", appState: appState, container: container)

        appState.activeTab = .pantry
        try renderAndSave(RootTabView(), fileName: "14_pantry_history.png", appState: appState, container: container)

        appState.activeTab = .dietitian
        try renderAndSave(RootTabView(), fileName: "15_ai_dietitian.png", appState: appState, container: container)

        // Modals & Dark Mode
        try renderAndSave(ProductVerdictView(record: poorRec), fileName: "16_verdict_poor.png", appState: appState, container: container)
        try renderAndSave(ProductVerdictView(record: cleanRec), fileName: "17_verdict_clean.png", appState: appState, container: container)
        try renderAndSave(ScannerView(), fileName: "18_scanner_barcode.png", appState: appState, container: container)
        try renderAndSave(SettingsView(), fileName: "19_settings.png", appState: appState, container: container)

        appState.activeTab = .home
        try renderAndSave(RootTabView(), fileName: "20_home_dark.png", appState: appState, container: container, isDark: true)
    }
}
