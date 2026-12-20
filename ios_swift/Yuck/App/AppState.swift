import Foundation
import CryptoKit
import SwiftUI
import SwiftData
import Observation

enum YuckTab: Hashable, Sendable {
    case home
    case activity
    case dietitian
    case settings
}

enum ScannerMode: String, CaseIterable, Hashable, Sendable {
    case barcode
    case label
}

enum PostDismissAction: Equatable, Sendable {
    case showPaywall
    case showScanner(ScannerMode)
    case showCompare
    case showNotFound(String)
}

struct PendingLabelPrompt: Identifiable, Sendable {
    let id = UUID()
    let barcode: String
    let facts: ProductFacts
    let verdict: ProductVerdict
}

@MainActor
@Observable
final class AppState {
    private static let profileKey = "yuck_swift_user_profile_v4"

    var profile: UserProfile {
        didSet { saveProfile() }
    }

    var activeTab: YuckTab = .home
    var isScannerPresented: Bool = false
    var scannerMode: ScannerMode = .barcode
    var isCompareSheetPresented: Bool = false
    var isPaywallPresented: Bool = false {
        didSet { if isPaywallPresented { paywallShownThisSession = true } }
    }
    /// True once any paywall has been shown in this app session; the review prompt never fires in such a session.
    var paywallShownThisSession: Bool = false
    /// Verdict of the most recently opened verdict sheet, read when that sheet is dismissed.
    var lastShownVerdictRaw: String? = nil
    var isProOverrideForTesting: Bool? = nil

    var selectedVerdictRecord: ScanRecord? = nil {
        didSet { if let rec = selectedVerdictRecord { lastShownVerdictRaw = rec.verdictRaw } }
    }
    var scannerPeekRecord: ScanRecord? = nil
    var comparePrefillRecord: ScanRecord? = nil
    var pendingVerdictRecord: ScanRecord? = nil
    var pendingPostDismissAction: PostDismissAction? = nil

    // Anti-misinfo prompts (mirrors Android ScanController)
    var pendingNotFoundBarcode: String? = nil
    var pendingLabelPrompt: PendingLabelPrompt? = nil

    // 2-phase instant scan status
    var isAnalyzingScan: Bool = false
    var isEnrichingVerdict: Bool = false
    var scanErrorMessage: String? = nil

    // Direct Ask AI prompt handoff to Dietitian
    var pendingDietitianPrompt: String? = nil

    // Search sheet trigger from Home/Scanner
    var isSearchSheetPresented: Bool = false

    let quotaService = UsageQuotaService()
    private var activeEnrichmentTask: Task<Void, Never>? = nil

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.profileKey),
           let decoded = try? JSONDecoder().decode(UserProfile.self, from: data) {
            self.profile = decoded
        } else {
            self.profile = .default
        }
    }

    var themeValues: EmeraldThemeValues {
        EmeraldThemeValues(isDark: profile.colorTheme == .deepPineDark)
    }

    var appLanguage: AppLanguage {
        AppLanguage(rawValue: profile.languageCode) ?? .en
    }

    var isPro: Bool {
        isProOverrideForTesting ?? PurchaseService.shared.isPro
    }

    func presentPaywall() {
        if isScannerPresented {
            pendingPostDismissAction = .showPaywall
            isScannerPresented = false
        } else if selectedVerdictRecord != nil {
            selectedVerdictRecord = nil
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
                self?.isPaywallPresented = true
            }
        } else {
            isPaywallPresented = true
        }
    }

    var remainingFreeScans: Int {
        quotaService.remainingFreeScans(isPro: isPro)
    }

    func t(_ key: String) -> String {
        L10n.t(key, lang: profile.languageCode)
    }

    func openScanner(mode: ScannerMode = .barcode) {
        scannerPeekRecord = nil
        scannerMode = mode
        isScannerPresented = true
    }

    func openPeekRecord(_ record: ScanRecord) {
        scannerPeekRecord = nil
        pendingVerdictRecord = record
        isScannerPresented = false
    }

    func handleVerdictDismissed() {
        if pendingVerdictRecord != nil || pendingPostDismissAction != nil {
            flushPendingAfterDismiss()
            return
        }
        let defaults = UserDefaults.standard
        let postScan1PaywallKey = "yuck_post_scan1_paywall_shown"
        if !isPro && !defaults.bool(forKey: postScan1PaywallKey) {
            defaults.set(true, forKey: postScan1PaywallKey)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
                self?.isPaywallPresented = true
            }
            return
        }
        // Only ask for a review after a positive moment: a clean (good/excellent) verdict,
        // never after a poor/bad result and never in a session where a paywall appeared.
        let positiveVerdict = lastShownVerdictRaw == Verdict.excellent.rawValue
            || lastShownVerdictRaw == Verdict.good.rawValue
        if quotaService.scansUsed >= 2, positiveVerdict, !paywallShownThisSession {
            let scans = quotaService.scansUsed
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(2))
                ReviewPromptManager.requestIfDelighted(completedUpgrades: 0, totalScans: scans)
            }
        }
    }

    func flushPendingAfterDismiss() {
        if let rec = pendingVerdictRecord {
            pendingVerdictRecord = nil
            selectedVerdictRecord = rec
            return
        }
        if let action = pendingPostDismissAction {
            pendingPostDismissAction = nil
            switch action {
            case .showPaywall:
                isPaywallPresented = true
            case .showScanner(let mode):
                openScanner(mode: mode)
            case .showCompare:
                isCompareSheetPresented = true
            case .showNotFound(let code):
                pendingNotFoundBarcode = code
            }
        }
    }

    func toggleBlacklistToken(_ token: String) {
        let trimmed = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if let idx = profile.personalBlacklist.firstIndex(where: { $0.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            profile.personalBlacklist.remove(at: idx)
        } else {
            profile.personalBlacklist.append(trimmed)
        }
    }

    func toggleLivingFocus(_ token: String) {
        let trimmed = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if let idx = profile.livingFocus.firstIndex(where: { $0.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            profile.livingFocus.remove(at: idx)
        } else {
            profile.livingFocus.append(trimmed)
        }
    }

    // MARK: - Barcode Scan (Instant Lookup + Anti-Misinfo Prompt + 2-Phase AI Enrichment)

    func scanBarcode(
        _ barcode: String,
        modelContext: ModelContext,
        existingRecords: [ScanRecord]
    ) async {
        guard !isAnalyzingScan else { return }
        let clean = barcode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }

        if let existing = existingRecords.first(where: { $0.barcode == clean }) {
            presentVerdictRecord(existing)
            return
        }

        guard quotaService.canPerformScan(identifier: clean, isPro: isPro) else {
            presentPaywallOrDismiss()
            return
        }

        isAnalyzingScan = true
        scanErrorMessage = nil
        defer { isAnalyzingScan = false }

        guard let lookedUp = await ProductLookupService.lookupBarcode(clean) else {
            // Never hallucinate "Scanned Product (barcode)" — ask user Food/Beauty/Name cleanly.
            if isScannerPresented {
                pendingPostDismissAction = .showNotFound(clean)
                isScannerPresented = false
            } else {
                pendingNotFoundBarcode = clean
            }
            return
        }

        let initialFacts = lookedUp.facts ?? ProductFacts(
            barcode: clean,
            name: lookedUp.name,
            brand: lookedUp.brand,
            category: lookedUp.isCosmetic ? .cosmetic : .food,
            isDataIncomplete: true,
            imageURL: lookedUp.imageURL,
            sources: ["database": .database]
        )

        let deterministicVerdict = ScoreReconciler.reconcile(
            verdict: ScoringEngine.scoreProduct(initialFacts, profile: profile),
            facts: initialFacts
        )

        if initialFacts.isDataIncomplete {
            // Stop & ask user to scan the nutrition table / INCI list so we never spread misinformation
            pendingLabelPrompt = PendingLabelPrompt(
                barcode: clean,
                facts: initialFacts,
                verdict: deterministicVerdict
            )
            return
        }

        // Complete database facts: show score IMMEDIATELY and enrich in background
        let record = saveAndPresent(
            barcode: clean,
            facts: initialFacts,
            verdict: deterministicVerdict,
            modelContext: modelContext,
            existingRecords: existingRecords
        )
        startBackgroundEnrichment(for: record, facts: initialFacts, modelContext: modelContext)
    }

    // MARK: - Product Name Search (Fetches Real Image + Anti-Misinfo Fallback)

    func scanProductName(
        _ query: String,
        ingredients: String? = nil,
        categoryOverride: ProductCategory? = nil,
        modelContext: ModelContext,
        existingRecords: [ScanRecord]
    ) async {
        guard !isAnalyzingScan else { return }
        let clean = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.count >= 2 else { return }

        if clean.count >= 8 && clean.allSatisfy(\.isNumber) {
            await scanBarcode(clean, modelContext: modelContext, existingRecords: existingRecords)
            return
        }

        let quotaKey = "query_\(stableHash(clean.lowercased()))"
        guard quotaService.canPerformScan(identifier: quotaKey, isPro: isPro) else {
            presentPaywallOrDismiss()
            return
        }

        isAnalyzingScan = true
        scanErrorMessage = nil
        defer { isAnalyzingScan = false }

        let manualIngredients = ingredients?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let preferCosm: Bool? = categoryOverride.map { $0 == .cosmetic }
        let matched = await ProductLookupService.fetchBestMatchByName(clean, isCosmetic: preferCosm)

        let resolvedCosm = categoryOverride.map { $0 == .cosmetic }
            ?? matched?.isCosmetic
            ?? ProductLookupService.isLikelyCosmetic(clean)
        let resolvedCategory: ProductCategory = categoryOverride ?? (resolvedCosm ? .cosmetic : .food)

        let combinedIngredients = !manualIngredients.isEmpty
            ? manualIngredients
            : (matched?.facts?.ingredientsText ?? "")
        let resolvedImage = matched?.imageURL ?? matched?.facts?.imageURL

        let additives = resolvedCosm ? [] : AdditiveDatabase.extractAdditives(from: combinedIngredients)
        let cosmeticIngs = resolvedCosm ? CosmeticDatabase.extractIngredients(from: combinedIngredients) : []
        let hasNut = matched?.facts?.nutrition?.kcal != nil
            || matched?.facts?.nutrition?.sugarG != nil
            || matched?.facts?.nutrition?.satFatG != nil
        let isIncomplete = combinedIngredients.isEmpty && (resolvedCosm || !hasNut)

        let resolvedBarcode = (matched?.barcode.isEmpty == false ? matched?.barcode : nil) ?? quotaKey
        let initialFacts = ProductFacts(
            barcode: resolvedBarcode,
            name: matched?.name ?? clean,
            brand: matched?.brand ?? "",
            category: resolvedCategory,
            nutrition: matched?.facts?.nutrition,
            servingSizeG: matched?.facts?.servingSizeG,
            ingredientsText: combinedIngredients,
            additives: additives,
            cosmeticIngredients: cosmeticIngs,
            novaGroup: matched?.facts?.novaGroup,
            isOrganic: matched?.facts?.isOrganic ?? false,
            isDataIncomplete: isIncomplete,
            imageURL: resolvedImage,
            sources: [
                !manualIngredients.isEmpty ? "label" : "database": !manualIngredients.isEmpty ? .label : .database
            ]
        )

        let deterministicVerdict = ScoreReconciler.reconcile(
            verdict: ScoringEngine.scoreProduct(initialFacts, profile: profile),
            facts: initialFacts
        )

        if isIncomplete {
            pendingLabelPrompt = PendingLabelPrompt(
                barcode: initialFacts.barcode ?? quotaKey,
                facts: initialFacts,
                verdict: deterministicVerdict
            )
            return
        }

        let record = saveAndPresent(
            barcode: initialFacts.barcode ?? quotaKey,
            facts: initialFacts,
            verdict: deterministicVerdict,
            modelContext: modelContext,
            existingRecords: existingRecords
        )
        startBackgroundEnrichment(for: record, facts: initialFacts, modelContext: modelContext)
    }

    // MARK: - Standalone Label OCR Scan

    func scanLabelOCR(
        _ ocrText: String,
        modelContext: ModelContext,
        existingRecords: [ScanRecord]
    ) async {
        guard !isAnalyzingScan else { return }
        let clean = ocrText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.count >= 6 else {
            scanErrorMessage = "Could not detect readable label text. Hold steadier in good light."
            return
        }

        // If user was resolving an incomplete barcode/product prompt, merge instead of creating blank!
        if pendingLabelPrompt != nil {
            await enrichPendingWithLabelOCR(clean, modelContext: modelContext, existingRecords: existingRecords)
            return
        }

        let quotaKey = "ocr_\(stableHash(clean.lowercased()))"
        guard quotaService.canPerformScan(identifier: quotaKey, isPro: isPro) else {
            presentPaywallOrDismiss()
            return
        }

        isAnalyzingScan = true
        scanErrorMessage = nil
        defer { isAnalyzingScan = false }

        let guessedTitle = clean
            .components(separatedBy: .newlines)
            .first(where: { $0.trimmingCharacters(in: .whitespaces).count >= 4 }) ?? "Scanned Label"
        let cleanName = String(guessedTitle.prefix(48))
        let isCosm = ProductLookupService.isLikelyCosmetic(cleanName) || clean.lowercased().contains("aqua") || clean.lowercased().contains("glycerin")

        let ocrFacts = ProductFacts(
            barcode: quotaKey,
            name: cleanName,
            brand: "",
            category: isCosm ? .cosmetic : .food,
            ingredientsText: clean,
            additives: isCosm ? [] : AdditiveDatabase.extractAdditives(from: clean),
            cosmeticIngredients: isCosm ? CosmeticDatabase.extractIngredients(from: clean) : [],
            isDataIncomplete: false,
            sources: ["label": .label]
        )

        let immediateVerdict = ScoreReconciler.reconcile(
            verdict: ScoringEngine.scoreProduct(ocrFacts, profile: profile),
            facts: ocrFacts
        )

        let record = saveAndPresent(
            barcode: quotaKey,
            facts: ocrFacts,
            verdict: immediateVerdict,
            modelContext: modelContext,
            existingRecords: existingRecords
        )
        startBackgroundEnrichment(for: record, facts: ocrFacts, ocrIngredients: clean, modelContext: modelContext)
    }

    // MARK: - Anti-Misinfo Prompt Continuations

    func enrichPendingWithLabelOCR(
        _ ocrText: String,
        modelContext: ModelContext,
        existingRecords: [ScanRecord]
    ) async {
        guard let pending = pendingLabelPrompt else { return }
        let cleanOCR = ocrText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleanOCR.count >= 4 else {
            scanErrorMessage = "Could not detect readable label text. Try closer with sharper focus."
            return
        }

        pendingLabelPrompt = nil
        isAnalyzingScan = true
        defer { isAnalyzingScan = false }

        var merged = pending.facts
        let isCosm = merged.category == .cosmetic
        merged.ingredientsText = cleanOCR
        merged.isDataIncomplete = false
        merged.additives = isCosm ? [] : AdditiveDatabase.extractAdditives(from: cleanOCR)
        merged.cosmeticIngredients = isCosm ? CosmeticDatabase.extractIngredients(from: cleanOCR) : []
        merged.sources["label"] = .label

        let immediateVerdict = ScoreReconciler.reconcile(
            verdict: ScoringEngine.scoreProduct(merged, profile: profile),
            facts: merged
        )

        let record = saveAndPresent(
            barcode: pending.barcode,
            facts: merged,
            verdict: immediateVerdict,
            modelContext: modelContext,
            existingRecords: existingRecords
        )
        startBackgroundEnrichment(for: record, facts: merged, ocrIngredients: cleanOCR, modelContext: modelContext)
    }

    func continueWithEstimate(
        modelContext: ModelContext,
        existingRecords: [ScanRecord]
    ) async {
        guard let pending = pendingLabelPrompt else { return }
        pendingLabelPrompt = nil

        var estVerdict = pending.verdict
        estVerdict.hasEstimates = true
        let cappedScore = min(estVerdict.score, 45)
        estVerdict = ProductVerdict(
            score: cappedScore,
            verdict: ScoringEngine.verdictForScore(cappedScore),
            negatives: estVerdict.negatives,
            positives: estVerdict.positives,
            overview: estVerdict.overview.isEmpty
                ? "Limited label data available. Score is capped at \(cappedScore)/100 until the back ingredient label is scanned."
                : estVerdict.overview,
            roast: estVerdict.roast,
            alternatives: estVerdict.alternatives,
            hasEstimates: true,
            cappedBy: min(estVerdict.cappedBy ?? 45, 45),
            servingSizeText: estVerdict.servingSizeText,
            isCosmetic: estVerdict.isCosmetic,
            breakdown: estVerdict.breakdown,
            keyTakeaways: estVerdict.keyTakeaways,
            triggeredBlacklistMatches: estVerdict.triggeredBlacklistMatches,
            bodyEffects: estVerdict.bodyEffects
        )

        let record = saveAndPresent(
            barcode: pending.barcode,
            facts: pending.facts,
            verdict: estVerdict,
            modelContext: modelContext,
            existingRecords: existingRecords
        )
        startBackgroundEnrichment(for: record, facts: pending.facts, modelContext: modelContext)
    }

    func submitNotFoundProduct(
        barcode: String,
        name: String,
        category: ProductCategory,
        ingredients: String?,
        modelContext: ModelContext,
        existingRecords: [ScanRecord]
    ) async {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleanName.count >= 2 else { return }
        pendingNotFoundBarcode = nil

        isAnalyzingScan = true
        defer { isAnalyzingScan = false }

        let isCosm = category == .cosmetic
        let ingText = ingredients?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let imageURL = await ProductLookupService.fetchProductImageURL(for: cleanName, isCosmetic: isCosm)

        let facts = ProductFacts(
            barcode: barcode,
            name: cleanName,
            brand: "",
            category: category,
            ingredientsText: ingText,
            additives: isCosm ? [] : AdditiveDatabase.extractAdditives(from: ingText),
            cosmeticIngredients: isCosm ? CosmeticDatabase.extractIngredients(from: ingText) : [],
            isDataIncomplete: ingText.isEmpty,
            imageURL: imageURL,
            sources: ["user": .label]
        )

        let verdict = ScoreReconciler.reconcile(
            verdict: ScoringEngine.scoreProduct(facts, profile: profile),
            facts: facts
        )

        if ingText.isEmpty {
            pendingLabelPrompt = PendingLabelPrompt(barcode: barcode, facts: facts, verdict: verdict)
            return
        }

        let record = saveAndPresent(
            barcode: barcode,
            facts: facts,
            verdict: verdict,
            modelContext: modelContext,
            existingRecords: existingRecords
        )
        startBackgroundEnrichment(for: record, facts: facts, ocrIngredients: ingText, modelContext: modelContext)
    }

    // MARK: - Product Sheet Actions (Food <-> Cosmetic Toggle, Ask AI, Demo Preview)

    func toggleProductCategory(for record: ScanRecord, modelContext: ModelContext) {
        let newCosmetic = !record.isCosmetic
        var facts = record.decodedFacts ?? ProductFacts(
            barcode: record.barcode,
            name: record.productName,
            brand: record.brand,
            category: newCosmetic ? .cosmetic : .food
        )
        facts.category = newCosmetic ? .cosmetic : .food
        if newCosmetic {
            facts.cosmeticIngredients = CosmeticDatabase.extractIngredients(from: facts.ingredientsText)
            facts.additives = []
        } else {
            facts.additives = AdditiveDatabase.extractAdditives(from: facts.ingredientsText)
            facts.cosmeticIngredients = []
        }

        let newVerdict = ScoreReconciler.reconcile(
            verdict: ScoringEngine.scoreProduct(facts, profile: profile),
            facts: facts
        )

        record.isCosmetic = newCosmetic
        record.categoryBucket = BetterScansEngine.inferCategoryBucket(
            name: facts.name,
            isCosmetic: newCosmetic,
            factsCategory: facts.category
        )
        record.score = newVerdict.score
        record.verdictRaw = newVerdict.verdict.rawValue
        if let fData = try? JSONEncoder().encode(facts) { record.factsJSON = fData }
        if let vData = try? JSONEncoder().encode(newVerdict) { record.verdictJSON = vData }
        try? modelContext.save()
    }

    func askAIAboutProduct(_ record: ScanRecord) {
        guard isPro else {
            presentPaywall()
            return
        }
        let kindWord = record.isCosmetic ? "skincare/cosmetic formula" : "ingredients and nutrition"
        pendingDietitianPrompt = "What do you think about \(record.productName) (Score \(record.score)/100)? Break down its \(kindWord) and tell me if I should keep or swap it."
        selectedVerdictRecord = nil
        activeTab = .dietitian
    }

    func openDemoProduct(_ facts: ProductFacts, modelContext: ModelContext, existingRecords: [ScanRecord]) {
        if let existing = existingRecords.first(where: { $0.productName == facts.name }) {
            presentVerdictRecord(existing)
            return
        }
        let verdict = ScoreReconciler.reconcile(
            verdict: ScoringEngine.scoreProduct(facts, profile: profile),
            facts: facts
        )
        let bucket = BetterScansEngine.inferCategoryBucket(
            name: facts.name,
            isCosmetic: verdict.isCosmetic,
            factsCategory: facts.category
        )
        let record = ScanRecord(
            barcode: facts.barcode ?? stableHash(facts.name),
            productName: facts.name,
            brand: facts.brand,
            categoryBucket: bucket,
            isCosmetic: verdict.isCosmetic,
            score: verdict.score,
            verdictRaw: verdict.verdict.rawValue,
            roast: verdict.roast ?? "",
            overview: verdict.overview,
            facts: facts,
            verdict: verdict
        )
        modelContext.insert(record)
        try? modelContext.save()
        presentVerdictRecord(record)
    }

    func openSwapPreview(alternative: Alternative, isCosmetic: Bool, modelContext: ModelContext) {
        guard isPro else {
            presentPaywall()
            return
        }
        let facts = ProductFacts(
            barcode: alternative.barcode ?? "swap_\(stableHash(alternative.name))",
            name: alternative.name,
            brand: alternative.brand,
            category: isCosmetic ? .cosmetic : .food,
            isDataIncomplete: false,
            imageURL: alternative.imageURL
        )
        let verdict = ProductVerdict(
            score: alternative.score,
            verdict: alternative.verdict,
            overview: alternative.reason ?? "Cleaner alternative to swap into your routine.",
            isCosmetic: isCosmetic,
            keyTakeaways: alternative.cleanHighlights
        )
        let record = ScanRecord(
            barcode: facts.barcode ?? stableHash(alternative.name),
            productName: facts.name,
            brand: facts.brand,
            categoryBucket: BetterScansEngine.inferCategoryBucket(
                name: facts.name,
                isCosmetic: isCosmetic,
                factsCategory: facts.category
            ),
            isCosmetic: isCosmetic,
            score: alternative.score,
            verdictRaw: alternative.verdict.rawValue,
            roast: "",
            overview: verdict.overview,
            facts: facts,
            verdict: verdict
        )
        selectedVerdictRecord = record
    }

    // MARK: - Helpers & Background Enrichment

    private func presentVerdictRecord(_ record: ScanRecord) {
        if isScannerPresented {
            if scannerMode == .barcode {
                scannerPeekRecord = record
            } else {
                pendingVerdictRecord = record
                isScannerPresented = false
            }
        } else {
            selectedVerdictRecord = record
        }
    }

    private func presentPaywallOrDismiss() {
        if isScannerPresented {
            pendingPostDismissAction = .showPaywall
            isScannerPresented = false
        } else {
            isPaywallPresented = true
        }
    }

    @discardableResult
    private func saveAndPresent(
        barcode: String,
        facts: ProductFacts,
        verdict: ProductVerdict,
        modelContext: ModelContext,
        existingRecords: [ScanRecord]
    ) -> ScanRecord {
        quotaService.consumeScanIfNeeded(identifier: barcode, isPro: isPro)

        let bucket = BetterScansEngine.inferCategoryBucket(
            name: facts.name,
            isCosmetic: verdict.isCosmetic,
            factsCategory: facts.category
        )

        let record = ScanRecord(
            barcode: barcode,
            productName: facts.name,
            brand: facts.brand,
            categoryBucket: bucket,
            isCosmetic: verdict.isCosmetic,
            score: verdict.score,
            verdictRaw: verdict.verdict.rawValue,
            roast: verdict.roast ?? "",
            overview: verdict.overview,
            facts: facts,
            verdict: verdict
        )
        modelContext.insert(record)

        if let upgrade = BetterScansEngine.buildSuggestedUpgrade(
            poorScanId: record.id,
            productName: facts.name,
            brand: facts.brand,
            score: verdict.score,
            categoryBucket: bucket,
            isCosmetic: verdict.isCosmetic,
            alternatives: verdict.alternatives
        ) {
            modelContext.insert(upgrade)
        }

        try? modelContext.save()

        AnalyticsService.shared.track("scan_success", props: [
            "score": verdict.score,
            "is_cosmetic": verdict.isCosmetic,
            "category": bucket
        ])

        presentVerdictRecord(record)
        return record
    }

    private func startBackgroundEnrichment(
        for record: ScanRecord,
        facts: ProductFacts,
        ocrIngredients: String? = nil,
        modelContext: ModelContext
    ) {
        activeEnrichmentTask?.cancel()
        isEnrichingVerdict = true
        let snapshotProfile = profile
        let recordID = record.id

        activeEnrichmentTask = Task { [weak self] in
            defer { self?.isEnrichingVerdict = false }

            async let aiTuple = DeepSeekAnalyzerService.analyzeProduct(
                barcode: facts.barcode ?? "",
                productName: facts.name,
                brand: facts.brand,
                existingFacts: facts,
                ocrIngredients: ocrIngredients,
                profile: snapshotProfile
            )

            async let fetchedImage: String? = facts.imageURL == nil
                ? ProductLookupService.fetchProductImageURL(
                    for: facts.name,
                    isCosmetic: facts.category == .cosmetic
                )
                : facts.imageURL

            let (enrichedFactsRaw, enrichedVerdict) = await aiTuple
            let resolvedImg = await fetchedImage

            guard !Task.isCancelled else { return }

            var finalFacts = enrichedFactsRaw
            if finalFacts.imageURL == nil { finalFacts.imageURL = resolvedImg }

            record.brand = finalFacts.brand.isEmpty ? record.brand : finalFacts.brand
            record.isCosmetic = enrichedVerdict.isCosmetic
            record.categoryBucket = BetterScansEngine.inferCategoryBucket(
                name: finalFacts.name,
                isCosmetic: enrichedVerdict.isCosmetic,
                factsCategory: finalFacts.category
            )
            record.score = enrichedVerdict.score
            record.verdictRaw = enrichedVerdict.verdict.rawValue
            if let r = enrichedVerdict.roast, !r.isEmpty { record.roast = r }
            if !enrichedVerdict.overview.isEmpty { record.overview = enrichedVerdict.overview }
            if let fData = try? JSONEncoder().encode(finalFacts) { record.factsJSON = fData }
            if let vData = try? JSONEncoder().encode(enrichedVerdict) { record.verdictJSON = vData }

            try? modelContext.save()
            if self?.selectedVerdictRecord?.id == recordID {
                self?.selectedVerdictRecord = record
            }
        }
    }

    private func stableHash(_ input: String) -> String {
        let digest = SHA256.hash(data: Data(input.utf8))
        return digest.prefix(8).map { String(format: "%02x", $0) }.joined()
    }

    func saveProfile() {
        if let data = try? JSONEncoder().encode(profile) {
            UserDefaults.standard.set(data, forKey: Self.profileKey)
        }
    }
}
