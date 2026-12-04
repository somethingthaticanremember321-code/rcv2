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

    private var pendingUpgrades: [UpgradeChecklistItem] { upgrades.filter { !$0.isCompleted } }
    private var completedUpgrades: [UpgradeChecklistItem] { upgrades.filter { $0.isCompleted } }

    private var pantryGrade: PantryGradeSummary {
        BetterScansEngine.computePantryGrade(
            scans: snapshots,
            completedUpgrades: completedUpgrades.count,
            pendingUpgrades: pendingUpgrades.count,
            pointsGained: completedUpgrades.reduce(0) { $0 + $1.scoreDelta }
        )
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                // Clean Header Row
                HStack(spacing: 12) {
                    Text("Yuck!")
                        .font(YuckTypography.screenTitle)
                        .foregroundStyle(theme.ink)

                    Spacer()

                    Button {
                        if !appState.isPro {
                            appState.isPaywallPresented = true
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Circle()
                                .fill(appState.isPro ? EmeraldPalette.vibrant : EmeraldPalette.scorePoor)
                                .frame(width: 7, height: 7)
                            Text(appState.isPro ? appState.t("pro_member") : "\(appState.remainingFreeScans) free scans")
                                .font(YuckTypography.caption)
                                .foregroundStyle(theme.ink)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(theme.card)
                        .clipShape(Capsule())
                        .overlay {
                            Capsule().stroke(theme.hairline, lineWidth: 1)
                        }
                    }
                    .buttonStyle(TactilePressStyle())

                    Button {
                        isSettingsPresented = true
                    } label: {
                        ZStack {
                            Circle()
                                .fill(theme.card)
                                .frame(width: 40, height: 40)
                                .overlay { Circle().stroke(theme.hairline, lineWidth: 1) }
                            YuckIconView(icon: .filterSliders, size: 17, color: theme.ink)
                        }
                    }
                    .buttonStyle(TactilePressStyle())
                    .accessibilityLabel("Settings")
                }
                .padding(.top, 4)

                // Compact Emerald Pantry Score Card
                Button {
                    isReportsPresented = true
                } label: {
                    HStack(spacing: 14) {
                        if scans.isEmpty {
                            FloatingSpotArt(name: "art_report_pantry_grade", size: 68)
                        } else {
                            AnimatedScoreRing(
                                score: pantryGrade.averageScore,
                                size: 74,
                                lineWidth: 7.5,
                                trackColor: .white.opacity(0.18),
                                textColor: .white,
                                ringColorOverride: EmeraldPalette.mintWhisper
                            )
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(appState.t("home_pantry_grade"))
                                .font(YuckTypography.caption)
                                .foregroundStyle(EmeraldPalette.mintWhisper)

                            Text(scans.isEmpty ? "Start your pantry score" : "Grade \(pantryGrade.letterGrade) · \(gradeHeadline(for: pantryGrade.averageScore))")
                                .font(YuckTypography.sectionHeadline)
                                .foregroundStyle(.white)
                                .fixedSize(horizontal: false, vertical: true)

                            Text(scans.isEmpty
                                 ? "Scan any food or skincare to see what stays and what to swap."
                                 : "\(scans.count) checked · \(pendingUpgrades.count) swap\(pendingUpgrades.count == 1 ? "" : "s") ready")
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(.white.opacity(0.84))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        YuckIconView(icon: .arrowRight, size: 16, color: EmeraldPalette.mintWhisper)
                    }
                    .padding(16)
                    .background(
                        LinearGradient(
                            colors: [EmeraldPalette.deepForest, Color(hex: 0x0C4536)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .shadow(color: EmeraldPalette.deepForest.opacity(0.24), radius: 16, x: 0, y: 8)
                }
                .buttonStyle(TactilePressStyle())
                .staggeredEntrance(0)

                // Rounded Search Bar + Quick Actions
                VStack(spacing: 10) {
                    HStack(spacing: 10) {
                        YuckIconView(icon: .searchLens, size: 17, color: theme.subtleInk)

                        TextField(appState.t("home_search_placeholder"), text: $searchText)
                            .font(YuckTypography.prose)
                            .foregroundStyle(theme.ink)
                            .submitLabel(.search)
                            .onSubmit { triggerSearch() }

                        if appState.isAnalyzingScan {
                            ProgressView().tint(EmeraldPalette.vibrant)
                        } else if !searchText.isEmpty {
                            Button(action: triggerSearch) {
                                YuckIconView(icon: .arrowRight, size: 16, color: .white)
                                    .frame(width: 32, height: 32)
                                    .background(EmeraldPalette.deepForest)
                                    .clipShape(Circle())
                            }
                            .buttonStyle(TactilePressStyle())
                        }
                    }
                    .padding(.horizontal, 16)
                    .frame(minHeight: 50)
                    .background(theme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(theme.hairline, lineWidth: 1)
                    }
                    .shadow(color: theme.cardShadow, radius: 10, y: 4)

                    HStack(spacing: 10) {
                        quickActionPill(icon: .ocrDocument, title: "Read back label") {
                            appState.openScanner(mode: .ocr)
                        }
                        quickActionPill(icon: .compareScale, title: "Compare items") {
                            appState.openScanner(mode: .compare)
                        }
                    }
                }
                .staggeredEntrance(1)

                // Your Clean Swaps Spotlight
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

                    if pendingUpgrades.isEmpty {
                        Button {
                            appState.openScanner(mode: .barcode)
                        } label: {
                            YuckCard(padding: 14) {
                                HStack(spacing: 12) {
                                    FloatingSpotArt(name: "art_empty_checklist_sprout", size: 50)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(scans.isEmpty ? "No swaps needed yet" : "You're all caught up!")
                                            .font(YuckTypography.listTitle)
                                            .foregroundStyle(theme.ink)
                                        Text(scans.isEmpty
                                             ? "Low-scoring scans automatically pair with a clean swap here."
                                             : "Every low-scoring item has been upgraded.")
                                            .font(YuckTypography.proseSmall)
                                            .foregroundStyle(theme.subtleInk)
                                    }
                                    Spacer()
                                    YuckIconView(icon: .arrowRight, size: 15, color: theme.subtleInk)
                                }
                            }
                        }
                        .buttonStyle(TactilePressStyle())
                    } else {
                        YuckCard(padding: 14) {
                            VStack(spacing: 0) {
                                let topUpgrades = Array(pendingUpgrades.prefix(1))
                                ForEach(Array(topUpgrades.enumerated()), id: \.element.id) { idx, item in
                                    Button {
                                        hapticCount += 1
                                        withAnimation(YuckMotion.bouncy) {
                                            item.isCompleted.toggle()
                                            item.completedAt = item.isCompleted ? Date() : nil
                                            try? modelContext.save()
                                        }
                                        AnalyticsService.shared.track("upgrade_checked_off", props: ["delta": item.scoreDelta])
                                        ReviewPromptManager.requestIfDelighted(
                                            completedUpgrades: completedUpgrades.count + 1,
                                            totalScans: scans.count
                                        )
                                    } label: {
                                        HStack(spacing: 10) {
                                            ProductThumbView(
                                                productName: item.cleanSwapName,
                                                categoryBucket: item.categoryBucket,
                                                isCosmetic: item.categoryBucket == "Skincare" || item.categoryBucket == "Haircare" || item.categoryBucket == "Body",
                                                size: 40
                                            )
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(item.cleanSwapName)
                                                    .font(YuckTypography.nunito(15, weight: .bold))
                                                    .foregroundStyle(theme.ink)
                                                    .lineLimit(2)
                                                    .fixedSize(horizontal: false, vertical: true)
                                                Text("Swap for \(item.poorProductName) (+\(item.scoreDelta) pts)")
                                                    .font(YuckTypography.proseSmall)
                                                    .foregroundStyle(theme.subtleInk)
                                                    .lineLimit(2)
                                                    .fixedSize(horizontal: false, vertical: true)
                                            }
                                            Spacer(minLength: 4)
                                            BotanicalCheckCircle(checked: item.isCompleted)
                                        }
                                        .padding(.vertical, 6)
                                        if idx < topUpgrades.count - 1 {
                                            YuckDivider(leadingInset: 50)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
                .staggeredEntrance(2)

                // Recent Scans Card
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(appState.t("home_recent_scans"))
                            .font(YuckTypography.sectionHeadline)
                            .foregroundStyle(theme.ink)
                        Spacer()
                        if !scans.isEmpty {
                            Button("All history") {
                                appState.activeTab = .pantry
                            }
                            .font(YuckTypography.proseSmall)
                            .foregroundStyle(EmeraldPalette.vibrant)
                        }
                    }

                    if scans.isEmpty {
                        YuckCard(padding: 14) {
                            HStack(spacing: 12) {
                                FloatingSpotArt(name: "art_empty_pantry_jar", size: 58)
                                VStack(alignment: .leading, spacing: 5) {
                                    Text("Try 3 sample items")
                                        .font(YuckTypography.subheadline)
                                        .foregroundStyle(theme.ink)
                                    Text("Compare Nacho Chips (29) vs Siete Chips (86) and La Roche-Posay.")
                                        .font(YuckTypography.proseSmall)
                                        .foregroundStyle(theme.subtleInk)
                                        .fixedSize(horizontal: false, vertical: true)

                                    Button {
                                        withAnimation(YuckMotion.snappy) {
                                            seedStarterSamples()
                                        }
                                    } label: {
                                        Text("Load Sample Basket")
                                            .font(YuckTypography.nunito(13.5, weight: .bold))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 8)
                                            .background(EmeraldPalette.deepForest)
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(TactilePressStyle())
                                    .padding(.top, 2)
                                }
                            }
                        }
                    } else {
                        YuckCard(padding: 14) {
                            VStack(spacing: 0) {
                                let recent = Array(scans.prefix(2))
                                ForEach(Array(recent.enumerated()), id: \.element.id) { idx, record in
                                    Button {
                                        appState.selectedVerdictRecord = record
                                    } label: {
                                        VStack(spacing: 0) {
                                            HStack(spacing: 10) {
                                                ProductThumbView(
                                                    productName: record.productName,
                                                    categoryBucket: record.categoryBucket,
                                                    isCosmetic: record.isCosmetic,
                                                    imageURL: record.decodedFacts?.imageURL,
                                                    size: 40
                                                )
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(record.productName)
                                                        .font(YuckTypography.nunito(15, weight: .bold))
                                                        .foregroundStyle(theme.ink)
                                                        .lineLimit(2)
                                                        .fixedSize(horizontal: false, vertical: true)
                                                    Text(record.brand.isEmpty ? record.categoryBucket : record.brand)
                                                        .font(YuckTypography.caption)
                                                        .foregroundStyle(theme.subtleInk)
                                                        .lineLimit(1)
                                                }
                                                Spacer(minLength: 4)
                                                YuckScoreBadge(score: record.score)
                                                YuckIconView(icon: .arrowRight, size: 12, color: theme.subtleInk)
                                            }
                                            .padding(.vertical, 8)
                                            if idx < recent.count - 1 {
                                                YuckDivider(leadingInset: 50)
                                            }
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
                .staggeredEntrance(3)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 108)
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

    private func gradeHeadline(for score: Int) -> String {
        if score >= 80 { return "Looking very clean" }
        if score >= 60 { return "Solid progress" }
        return "Room for clean swaps"
    }

    private func quickActionPill(icon: YuckIcon, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                YuckIconView(icon: icon, size: 15, color: theme.interactiveTint)
                Text(title)
                    .font(YuckTypography.proseSmall)
                    .foregroundStyle(theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(theme.hairline, lineWidth: 1)
            }
        }
        .buttonStyle(TactilePressStyle())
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
