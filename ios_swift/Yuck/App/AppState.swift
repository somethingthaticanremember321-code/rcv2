import Foundation
import CryptoKit
import SwiftUI
import SwiftData
import Observation

enum YuckTab: Hashable, Sendable {
    case home
    case checklist
    case pantry
    case dietitian
}

enum ScannerMode: String, CaseIterable, Hashable, Sendable {
    case barcode
    case ocr
    case compare
}

enum PostDismissAction: Equatable, Sendable {
    case showPaywall
    case showScanner(ScannerMode)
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
    var isPaywallPresented: Bool = false
    var selectedVerdictRecord: ScanRecord? = nil
    var comparePrefillRecord: ScanRecord? = nil
    var pendingVerdictRecord: ScanRecord? = nil
    var pendingPostDismissAction: PostDismissAction? = nil

    var isAnalyzingScan: Bool = false
    var scanErrorMessage: String? = nil

    let quotaService = UsageQuotaService()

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
        PurchaseService.shared.isPro
    }

    var remainingFreeScans: Int {
        quotaService.remainingFreeScans(isPro: isPro)
    }

    func t(_ key: String) -> String {
        L10n.t(key, lang: profile.languageCode)
    }

    func openScanner(mode: ScannerMode = .barcode) {
        scannerMode = mode
        isScannerPresented = true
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

    func scanBarcode(
        _ barcode: String,
        modelContext: ModelContext,
        existingRecords: [ScanRecord]
    ) async {
        guard !isAnalyzingScan else { return }
        let clean = barcode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }

        if let existing = existingRecords.first(where: { $0.barcode == clean }) {
            if isScannerPresented {
                pendingVerdictRecord = existing
                isScannerPresented = false
            } else {
                selectedVerdictRecord = existing
            }
            return
        }

        guard quotaService.canPerformScan(identifier: clean, isPro: isPro) else {
            if isScannerPresented {
                pendingPostDismissAction = .showPaywall
                isScannerPresented = false
            } else {
                isPaywallPresented = true
            }
            return
        }

        isAnalyzingScan = true
        scanErrorMessage = nil
        defer { isAnalyzingScan = false }

        let lookedUp = await ProductLookupService.lookupBarcode(clean)
        let productName = lookedUp?.name ?? "Scanned Product (\(clean))"
        let brand = lookedUp?.brand ?? ""

        let (facts, verdict) = await DeepSeekAnalyzerService.analyzeProduct(
            barcode: clean,
            productName: productName,
            brand: brand,
            existingFacts: lookedUp?.facts,
            profile: profile
        )

        finalizeScan(
            barcode: clean,
            facts: facts,
            verdict: verdict,
            modelContext: modelContext,
            existingRecords: existingRecords
        )
    }

    func scanProductName(
        _ query: String,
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
            if isScannerPresented {
                pendingPostDismissAction = .showPaywall
                isScannerPresented = false
            } else {
                isPaywallPresented = true
            }
            return
        }

        isAnalyzingScan = true
        scanErrorMessage = nil
        defer { isAnalyzingScan = false }

        let (facts, verdict) = await DeepSeekAnalyzerService.analyzeProduct(
            barcode: quotaKey,
            productName: clean,
            brand: "",
            existingFacts: nil,
            profile: profile
        )

        finalizeScan(
            barcode: quotaKey,
            facts: facts,
            verdict: verdict,
            modelContext: modelContext,
            existingRecords: existingRecords
        )
    }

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

        let quotaKey = "ocr_\(stableHash(clean.lowercased()))"
        guard quotaService.canPerformScan(identifier: quotaKey, isPro: isPro) else {
            if isScannerPresented {
                pendingPostDismissAction = .showPaywall
                isScannerPresented = false
            } else {
                isPaywallPresented = true
            }
            return
        }

        isAnalyzingScan = true
        scanErrorMessage = nil
        defer { isAnalyzingScan = false }

        let guessedTitle = clean
            .components(separatedBy: .newlines)
            .first(where: { $0.trimmingCharacters(in: .whitespaces).count >= 4 }) ?? "Scanned Label"

        let (facts, verdict) = await DeepSeekAnalyzerService.analyzeProduct(
            barcode: quotaKey,
            productName: String(guessedTitle.prefix(48)),
            brand: "",
            existingFacts: nil,
            ocrIngredients: clean,
            profile: profile
        )

        finalizeScan(
            barcode: quotaKey,
            facts: facts,
            verdict: verdict,
            modelContext: modelContext,
            existingRecords: existingRecords
        )
    }

    private func finalizeScan(
        barcode: String,
        facts: ProductFacts,
        verdict: ProductVerdict,
        modelContext: ModelContext,
        existingRecords: [ScanRecord]
    ) {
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

        if isScannerPresented {
            pendingVerdictRecord = record
            isScannerPresented = false
        } else {
            selectedVerdictRecord = record
        }

        let totalScans = existingRecords.count + 1
        if verdict.score >= 70 && totalScans >= 3 {
            ReviewPromptManager.requestIfDelighted(completedUpgrades: 0, totalScans: totalScans)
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
