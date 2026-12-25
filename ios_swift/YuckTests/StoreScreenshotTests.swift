import XCTest
import SwiftUI
import SwiftData
@testable import Yuck

/// Captures the six real app screens used in the App Store screenshots, with made-up products and no brands.
/// Output: Documents/ui_screenshots at 3x. English is store_1.png to store_6.png, other languages are
/// store_ar_1.png and so on. The "nohalal" files show the verdict with the default diet.
@MainActor
final class StoreScreenshotTests: XCTestCase {
    private let gummies = ProductFacts(
        barcode: "0000000000017",
        name: "Fruit Gummies",
        brand: "Sample product",
        category: .food,
        nutrition: NutritionPer100(kcal: 340, carbsG: 78, sugarG: 46, fatG: 0.4, satFatG: 0.1, saltG: 0.1, fiberG: 0.2, proteinG: 6),
        servingSizeG: 30,
        ingredientsText: "Sugar, glucose syrup, gelatin, palm oil, citric acid (E330), flavouring, colour E120, emulsifier E471",
        additives: AdditiveDatabase.extractAdditives(from: "citric acid (E330), colour E120, emulsifier E471"),
        novaGroup: 4,
        sources: ["label": .label]
    )

    private let crisps = ProductFacts(
        barcode: "0000000000024",
        name: "Baked Lentil Crisps",
        brand: "Sample product",
        category: .food,
        nutrition: NutritionPer100(kcal: 390, carbsG: 58, sugarG: 2, fatG: 9, satFatG: 1, saltG: 0.6, fiberG: 9, proteinG: 19),
        servingSizeG: 30,
        ingredientsText: "Lentil flour, olive oil, sea salt",
        novaGroup: 2,
        sources: ["label": .label]
    )

    private let cream: ProductFacts = {
        let text = "Aqua, Glycerin, Isopropyl Myristate, Cetyl Alcohol, Panthenol, Tocopherol, Xanthan Gum, Parfum, Limonene, Citric Acid"
        return ProductFacts(
            barcode: "0000000000031",
            name: "Daily Face Cream",
            brand: "Sample product",
            category: .cosmetic,
            ingredientsText: text,
            cosmeticIngredients: CosmeticDatabase.extractIngredients(from: text),
            sources: ["label": .label]
        )
    }()

    func testCaptureStoreScreens() throws {
        for language in [AppLanguage.en, .ar, .tr, .es] {
            try captureScreens(in: language)
        }
    }

    private func captureScreens(in language: AppLanguage) throws {
        let prefix = language == .en ? "store_" : "store_\(language.rawValue)_"
        var profile = UserProfile.default
        profile.languageCode = language.rawValue
        profile.hasCompletedOnboarding = true
        profile.diet = .halal
        profile.skinProfile = .oilyAcne

        let container = try makeContainer()
        let context = container.mainContext

        let food = record(gummies, bucket: "Snacks", profile: profile)
        let swap = record(crisps, bucket: "Snacks", profile: profile)
        let skin = record(cream, bucket: "Skincare", profile: profile)
        [food, swap, skin].forEach { context.insert($0) }
        context.insert(UpgradeChecklistItem(
            poorScanId: food.id,
            poorProductName: food.productName,
            poorBrand: food.brand,
            poorScore: food.score,
            cleanSwapName: swap.productName,
            cleanSwapBrand: swap.brand,
            cleanSwapScore: swap.score,
            swapReason: "Three simple ingredients and far less sugar.",
            categoryBucket: "Snacks"
        ))
        try context.save()

        // Setting the profile saves it to UserDefaults, so put the old one back for the next language and other tests.
        let appState = AppState()
        let savedProfile = appState.profile
        appState.profile = profile
        appState.isProOverrideForTesting = true
        defer {
            appState.isProOverrideForTesting = nil
            appState.profile = savedProfile
        }

        try capture(ProductVerdictView(record: food), "\(prefix)1.png", appState, container)
        try capture(NotFoundSheet(barcode: "0000000000017"), "\(prefix)2.png", appState, container)
        try capture(ProductVerdictView(record: food, initialExpandedRowID: "additives"), "\(prefix)3.png", appState, container)
        try capture(ProductVerdictView(record: skin), "\(prefix)4.png", appState, container)

        // The compare sheet as RootTabView presents it, holding only the two sample foods.
        let compareContainer = try makeContainer()
        let compareFood = record(gummies, bucket: "Snacks", profile: profile)
        compareContainer.mainContext.insert(compareFood)
        compareContainer.mainContext.insert(record(crisps, bucket: "Snacks", profile: profile))
        try compareContainer.mainContext.save()
        appState.comparePrefillRecord = compareFood
        let compare = NavigationStack {
            ShelfCompareView()
                .navigationTitle("Compare Products")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Close") {}
                            .foregroundStyle(EmeraldPalette.vibrant)
                    }
                }
        }
        try capture(compare, "\(prefix)5.png", appState, compareContainer)
        appState.comparePrefillRecord = nil

        appState.activeTab = .home
        try capture(RootTabView(), "\(prefix)6.png", appState, container)

        if language == .en || language == .ar {
            profile.diet = UserProfile.default.diet
            appState.profile = profile
            let plain = record(gummies, bucket: "Snacks", profile: profile)
            context.insert(plain)
            try context.save()
            try capture(ProductVerdictView(record: plain), "\(prefix)nohalal_1.png", appState, container)
            try capture(ProductVerdictView(record: plain, initialExpandedRowID: "additives"), "\(prefix)nohalal_3.png", appState, container)
        }
    }

    private func makeContainer() throws -> ModelContainer {
        let schema = Schema([ScanRecord.self, UpgradeChecklistItem.self, ShoppingListItem.self, ChatMessageRecord.self])
        return try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
    }

    private func record(_ facts: ProductFacts, bucket: String, profile: UserProfile) -> ScanRecord {
        let verdict = ScoreReconciler.reconcile(verdict: ScoringEngine.scoreProduct(facts, profile: profile), facts: facts)
        return ScanRecord(
            barcode: facts.barcode ?? "",
            productName: facts.name,
            brand: facts.brand,
            categoryBucket: bucket,
            isCosmetic: facts.category == .cosmetic,
            score: verdict.score,
            verdictRaw: verdict.verdict.rawValue,
            roast: verdict.roast ?? "",
            overview: verdict.overview,
            facts: facts,
            verdict: verdict
        )
    }

    private func capture<V: View>(_ view: V, _ fileName: String, _ appState: AppState, _ container: ModelContainer) throws {
        let frame = CGRect(x: 0, y: 0, width: 393, height: 852)
        let root = view
            .environment(appState)
            .environment(\.emeraldTheme, EmeraldThemeValues(isDark: false))
            .environment(\.layoutDirection, appState.appLanguage.layoutDirection)
            .environment(\.yuckAnimationsEnabled, false)
            .preferredColorScheme(.light)
            .modelContainer(container)

        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        let window = scene.map { UIWindow(windowScene: $0) } ?? UIWindow(frame: frame)
        window.frame = frame
        let hosting = UIHostingController(rootView: root)
        hosting.view.frame = frame
        window.rootViewController = hosting
        window.makeKeyAndVisible()
        hosting.view.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.4))
        hosting.view.layoutIfNeeded()

        let format = UIGraphicsImageRendererFormat()
        format.scale = 3
        let image = UIGraphicsImageRenderer(bounds: frame, format: format).image { _ in
            window.drawHierarchy(in: frame, afterScreenUpdates: true)
        }
        window.isHidden = true

        let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ui_screenshots", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try XCTUnwrap(image.pngData()).write(to: folder.appendingPathComponent(fileName))
    }
}
