import SwiftUI
import SwiftData

struct HomeCockpitView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \ScanRecord.scannedAt, order: .reverse) private var scans: [ScanRecord]
    @Query(sort: \UpgradeChecklistItem.createdAt, order: .reverse) private var upgrades: [UpgradeChecklistItem]

    @State private var searchText: String = ""
    @State private var isSettingsPresented: Bool = false
    @State private var isReportsPresented: Bool = false
    @State private var hapticCount: Int = 0

    private var snapshots: [ScanSnapshot] {
        scans.map {
            ScanSnapshot(
                id: $0.id,
                barcode: $0.barcode,
                productName: $0.productName,
                brand: $0.brand,
                categoryBucket: $0.categoryBucket,
                isCosmetic: $0.isCosmetic,
                score: $0.score,
                scannedAt: $0.scannedAt
            )
        }
    }

    private var pendingUpgrades: [UpgradeChecklistItem] {
        upgrades.filter { !$0.isCompleted }
    }

    private var completedUpgrades: [UpgradeChecklistItem] {
        upgrades.filter { $0.isCompleted }
    }

    private var pantryGrade: PantryGradeSummary {
        BetterScansEngine.computePantryGrade(
            scans: snapshots,
            completedUpgrades: completedUpgrades.count,
            pendingUpgrades: pendingUpgrades.count,
            pointsGained: completedUpgrades.reduce(0) { $0 + $1.scoreDelta }
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // HERO DEEP EMERALD BAND
                EditorialBand(background: EmeraldPalette.deepForest, verticalPadding: 22) {
                    HStack {
                        Text("YUCK!")
                            .font(YuckTypography.dmSans(20, weight: .black))
                            .tracking(1.5)
                            .foregroundStyle(.white)

                        Spacer()

                        Button {
                            if !appState.isPro {
                                appState.isPaywallPresented = true
                            }
                        } label: {
                            Text(appState.isPro ? appState.t("pro_member") : "\(appState.remainingFreeScans) FREE SCANS LEFT")
                                .font(YuckTypography.actor(11))
                                .tracking(1.1)
                                .foregroundStyle(EmeraldPalette.deepForest)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(EmeraldPalette.mintWhisper)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)

                        Button {
                            isSettingsPresented = true
                        } label: {
                            YuckIconView(icon: .filterSliders, size: 19, color: .white)
                                .frame(width: 40, height: 40)
                        }
                        .accessibilityLabel("Settings")
                    }

                    Spacer().frame(height: 18)

                    HStack(alignment: .center, spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(appState.t("home_pantry_grade"))
                                .editorialEyebrow(EmeraldPalette.mintWhisper)
                            HStack(alignment: .firstTextBaseline, spacing: 12) {
                                Text(pantryGrade.letterGrade)
                                    .font(YuckTypography.heroGrade)
                                    .foregroundStyle(.white)
                                if pantryGrade.averageScore > 0 {
                                    Text("\(pantryGrade.averageScore)/100 AVG")
                                        .font(YuckTypography.metadata)
                                        .foregroundStyle(EmeraldPalette.mintWhisper)
                                }
                            }
                            Text(scans.isEmpty
                                 ? "Scan your first food or cosmetic to benchmark your home pantry."
                                 : "\(completedUpgrades.count) upgrades checked · +\(pantryGrade.totalPointsGained) pts gained")
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(.white.opacity(0.86))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        Button {
                            isReportsPresented = true
                        } label: {
                            EditorialSpotArt(name: "art_report_pantry_grade", size: 84, onDarkSurface: true)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("View Pantry Reports")
                    }
                }

                // SEARCH & QUICK MODES BAND
                EditorialBand(background: theme.softBand, verticalPadding: 16) {
                    HStack(spacing: 12) {
                        YuckIconView(icon: .searchLens, size: 18, color: theme.subtleInk)
                        TextField(appState.t("home_search_placeholder"), text: $searchText)
                            .font(YuckTypography.prose)
                            .foregroundStyle(theme.ink)
                            .submitLabel(.search)
                            .onSubmit { triggerSearch() }
                        if appState.isAnalyzingScan {
                            ProgressView().tint(EmeraldPalette.vibrant)
                        } else if !searchText.isEmpty {
                            Button(action: triggerSearch) {
                                YuckIconView(icon: .arrowRight, size: 18, color: EmeraldPalette.vibrant)
                                    .frame(width: 36, height: 36)
                            }
                        }
                    }
                    .padding(.bottom, 10)
                    HairlineRule()

                    HStack(spacing: 20) {
                        Button {
                            appState.openScanner(mode: .ocr)
                        } label: {
                            HStack(spacing: 6) {
                                YuckIconView(icon: .ocrDocument, size: 15, color: theme.deep)
                                Text(appState.t("scan_ocr"))
                                    .font(YuckTypography.proseSmall)
                                    .foregroundStyle(theme.ink)
                            }
                            .frame(minHeight: 38)
                        }
                        .buttonStyle(.plain)

                        Button {
                            appState.openScanner(mode: .compare)
                        } label: {
                            HStack(spacing: 6) {
                                YuckIconView(icon: .compareScale, size: 15, color: theme.deep)
                                Text(appState.t("scan_compare"))
                                    .font(YuckTypography.proseSmall)
                                    .foregroundStyle(theme.ink)
                            }
                            .frame(minHeight: 38)
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Button {
                            isReportsPresented = true
                        } label: {
                            Text("Weekly Report →")
                                .font(YuckTypography.nunito(13, weight: .bold))
                                .foregroundStyle(EmeraldPalette.vibrant)
                                .frame(minHeight: 38)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 6)
                }

                // SIGNATURE BETTER-SCANS PRIORITY SECTION
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(appState.t("home_better_scans_title"))
                            .font(YuckTypography.sectionHeadline)
                            .foregroundStyle(theme.ink)
                        Spacer()
                        Button("See all") {
                            appState.activeTab = .checklist
                        }
                        .font(YuckTypography.proseSmall)
                        .foregroundStyle(EmeraldPalette.vibrant)
                    }
                    .padding(.top, 22)

                    if pendingUpgrades.isEmpty {
                        Button {
                            appState.openScanner(mode: .barcode)
                        } label: {
                            AccentRailRow(
                                railColor: EmeraldPalette.vibrant,
                                eyebrow: "CLEAN QUEUE",
                                title: scans.isEmpty ? "Scan any snack, drink or skincare item" : "No pending swaps right now",
                                subtitle: scans.isEmpty ? "Any item scoring below 50 queues an 80+ replacement here automatically." : "Tap to compare products or check Best by Category.",
                                showHairline: false
                            ) {
                                EditorialSpotArt(name: "art_empty_checklist_sprout", size: 52)
                            }
                        }
                        .buttonStyle(.plain)
                    } else {
                        ForEach(pendingUpgrades.prefix(2)) { item in
                            Button {
                                hapticCount += 1
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                    item.isCompleted.toggle()
                                    item.completedAt = item.isCompleted ? Date() : nil
                                    try? modelContext.save()
                                }
                                AnalyticsService.shared.track("upgrade_checked_off", props: ["delta": item.scoreDelta])
                                ReviewPromptManager.requestIfDelighted(completedUpgrades: completedUpgrades.count + 1, totalScans: scans.count)
                            } label: {
                                AccentRailRow(
                                    railColor: item.isCompleted ? EmeraldPalette.vibrant : theme.warnInk,
                                    eyebrow: "UPGRADE +\(item.scoreDelta) PTS · \(item.poorScore) → \(item.cleanSwapScore)",
                                    title: item.cleanSwapName,
                                    subtitle: "Replaces \(item.poorProductName)"
                                ) {
                                    BotanicalCheckCircle(checked: item.isCompleted)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 22)

                // RECENT SCANS HAIRLINE LEDGER
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(appState.t("home_recent_scans"))
                            .font(YuckTypography.sectionHeadline)
                            .foregroundStyle(theme.ink)
                        Spacer()
                        if !scans.isEmpty {
                            Button("History") {
                                appState.activeTab = .pantry
                            }
                            .font(YuckTypography.proseSmall)
                            .foregroundStyle(EmeraldPalette.vibrant)
                        }
                    }
                    .padding(.top, 26)

                    if scans.isEmpty {
                        EditorialBand(background: theme.softBand, horizontalPadding: 16, verticalPadding: 18) {
                            HStack(spacing: 14) {
                                EditorialSpotArt(name: "art_empty_pantry_jar", size: 64)
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Try a Live Instant Sample")
                                        .font(YuckTypography.subheadline)
                                        .foregroundStyle(theme.ink)
                                    Text("Inspect Siete Chips (90) vs Nacho Chips (22) or CeraVe Cleanser.")
                                        .font(YuckTypography.proseSmall)
                                        .foregroundStyle(theme.subtleInk)
                                    Button("Load Sample Basket") {
                                        seedStarterSamples()
                                    }
                                    .font(YuckTypography.nunito(14, weight: .extraBold))
                                    .foregroundStyle(EmeraldPalette.vibrant)
                                    .padding(.top, 4)
                                }
                            }
                        }
                    } else {
                        ForEach(scans.prefix(6)) { record in
                            Button {
                                appState.selectedVerdictRecord = record
                            } label: {
                                AccentRailRow(
                                    railColor: theme.verdictColor(for: record.score),
                                    eyebrow: "\(record.categoryBucket.uppercased()) · \(record.brand.isEmpty ? "PRODUCT" : record.brand.uppercased())",
                                    title: record.productName,
                                    subtitle: record.roast
                                ) {
                                    HStack(spacing: 8) {
                                        Text("\(record.score)")
                                            .font(YuckTypography.tabularNumber)
                                            .foregroundStyle(theme.verdictColor(for: record.score))
                                        YuckIconView(icon: .arrowRight, size: 14, color: theme.subtleInk)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 28)
            }
        }
        .background(theme.canvas)
        .sensoryFeedback(.success, trigger: hapticCount)
        .sheet(isPresented: $isSettingsPresented) {
            SettingsView()
        }
        .sheet(isPresented: $isReportsPresented) {
            PantryReportsView()
        }
    }

    private func triggerSearch() {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return }
        Task {
            await appState.scanProductName(query, modelContext: modelContext, existingRecords: scans)
            searchText = ""
        }
    }

    private func seedStarterSamples() {
        let samples = [DemoProducts.demoPoorSnackFacts, DemoProducts.demoCleanSwapFacts, DemoProducts.demoCosmeticFacts]
        for facts in samples {
            let verdict = ScoreReconciler.reconcile(
                verdict: ScoringEngine.scoreProduct(facts, profile: appState.profile),
                facts: facts
            )
            let bucket = BetterScansEngine.inferCategoryBucket(name: facts.name, isCosmetic: verdict.isCosmetic, factsCategory: facts.category)
            let record = ScanRecord(
                barcode: facts.barcode ?? UUID().uuidString,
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
            if let upg = BetterScansEngine.buildSuggestedUpgrade(
                poorScanId: record.id,
                productName: facts.name,
                brand: facts.brand,
                score: verdict.score,
                categoryBucket: bucket,
                isCosmetic: verdict.isCosmetic,
                alternatives: verdict.alternatives
            ) {
                modelContext.insert(upg)
            }
        }
        try? modelContext.save()
    }
}
