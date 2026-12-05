import SwiftUI
import SwiftData

struct HomeCockpitView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \ScanRecord.scannedAt, order: .reverse) private var scans: [ScanRecord]
    @Query(sort: \UpgradeChecklistItem.createdAt, order: .reverse) private var upgrades: [UpgradeChecklistItem]

    @State private var isReportsPresented: Bool = false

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
            VStack(alignment: .leading, spacing: 16) {
                // Header: Brand + Food/Beauty Tag + Quota Pill
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Yuck!")
                            .font(YuckTypography.screenTitle)
                            .foregroundStyle(theme.ink)
                        Text("Food & Cosmetic Scanner")
                            .font(YuckTypography.caption)
                            .foregroundStyle(EmeraldPalette.vibrant)
                    }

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
                }
                .padding(.top, 4)

                // Android-Simple 2-Button Hero Action Row: Scan & Type a Name
                HStack(spacing: 10) {
                    Button {
                        appState.openScanner(mode: .barcode)
                    } label: {
                        HStack(spacing: 10) {
                            ZStack {
                                Circle()
                                    .fill(Color.white.opacity(0.18))
                                    .frame(width: 36, height: 36)
                                YuckIconView(icon: .scanFrame, size: 18, color: .white)
                            }
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Scan Product")
                                    .font(YuckTypography.nunito(15, weight: .extraBold))
                                    .foregroundStyle(.white)
                                Text("Barcode or label")
                                    .font(YuckTypography.caption)
                                    .foregroundStyle(.white.opacity(0.8))
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity)
                        .background(
                            LinearGradient(
                                colors: [EmeraldPalette.vibrant, EmeraldPalette.deepForest],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .shadow(color: EmeraldPalette.deepForest.opacity(0.24), radius: 12, y: 6)
                    }
                    .buttonStyle(TactilePressStyle())

                    Button {
                        appState.isSearchSheetPresented = true
                    } label: {
                        HStack(spacing: 10) {
                            ZStack {
                                Circle()
                                    .fill(theme.softBand)
                                    .frame(width: 36, height: 36)
                                YuckIconView(icon: .searchLens, size: 17, color: theme.ink)
                            }
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Type a Name")
                                    .font(YuckTypography.nunito(15, weight: .bold))
                                    .foregroundStyle(theme.ink)
                                Text("Food or skincare")
                                    .font(YuckTypography.caption)
                                    .foregroundStyle(theme.subtleInk)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity)
                        .background(theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(theme.hairline, lineWidth: 1)
                        }
                    }
                    .buttonStyle(TactilePressStyle())
                }
                .staggeredEntrance(0)

                // Compact Health & Beauty Score Card
                Button {
                    isReportsPresented = true
                } label: {
                    HStack(spacing: 14) {
                        if scans.isEmpty {
                            FloatingSpotArt(name: "art_report_pantry_grade", size: 60)
                        } else {
                            AnimatedScoreRing(
                                score: pantryGrade.averageScore,
                                size: 64,
                                lineWidth: 6.5,
                                trackColor: .white.opacity(0.18),
                                textColor: .white,
                                ringColorOverride: EmeraldPalette.mintWhisper
                            )
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            Text("Your Clean Routine")
                                .font(YuckTypography.caption)
                                .foregroundStyle(EmeraldPalette.mintWhisper)

                            Text(scans.isEmpty ? "Check foods & skincare" : "Grade \(pantryGrade.letterGrade) · \(gradeHeadline(for: pantryGrade.averageScore))")
                                .font(YuckTypography.subheadline)
                                .foregroundStyle(.white)
                                .fixedSize(horizontal: false, vertical: true)

                            Text(scans.isEmpty
                                 ? "Scan groceries and cosmetics to catch toxins fast."
                                 : "\(scans.count) scanned · \(pendingUpgrades.count) clean \(pendingUpgrades.count == 1 ? "swap" : "swaps") ready")
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(.white.opacity(0.84))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        YuckIconView(icon: .arrowRight, size: 15, color: EmeraldPalette.mintWhisper)
                    }
                    .padding(16)
                    .background(
                        LinearGradient(
                            colors: [EmeraldPalette.deepForest, Color(hex: 0x0C4536)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
                .buttonStyle(TactilePressStyle())
                .staggeredEntrance(1)

                // Recent Scans OR Instant Clickable Food & Cosmetic Samples
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(scans.isEmpty ? "Try Instant Examples" : appState.t("home_recent_scans"))
                            .font(YuckTypography.sectionHeadline)
                            .foregroundStyle(theme.ink)
                        Spacer()
                        if !scans.isEmpty {
                            Button("See all") {
                                appState.activeTab = .activity
                            }
                            .font(YuckTypography.proseSmall)
                            .foregroundStyle(EmeraldPalette.vibrant)
                        }
                    }

                    if scans.isEmpty {
                        VStack(spacing: 8) {
                            demoSampleRow(DemoProducts.demoPoorSnackFacts, tag: "Food")
                            demoSampleRow(DemoProducts.demoCosmeticFacts, tag: "Beauty")
                            demoSampleRow(DemoProducts.demoCleanSwapFacts, tag: "Food")
                            demoSampleRow(DemoProducts.demoPoorCosmeticFacts, tag: "Beauty")
                        }
                    } else {
                        YuckCard(padding: 14) {
                            VStack(spacing: 0) {
                                let recent = Array(scans.prefix(4))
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
                                                    size: 44
                                                )
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(record.productName)
                                                        .font(YuckTypography.nunito(15, weight: .bold))
                                                        .foregroundStyle(theme.ink)
                                                        .lineLimit(2)
                                                        .fixedSize(horizontal: false, vertical: true)
                                                    HStack(spacing: 6) {
                                                        Text(record.isCosmetic ? "Beauty" : "Food")
                                                            .font(YuckTypography.nunito(10, weight: .bold))
                                                            .foregroundStyle(EmeraldPalette.deepForest)
                                                            .padding(.horizontal, 6)
                                                            .padding(.vertical, 2)
                                                            .background(EmeraldPalette.mintWhisper.opacity(0.45))
                                                            .clipShape(Capsule())
                                                        Text(record.brand.isEmpty ? record.categoryBucket : record.brand)
                                                            .font(YuckTypography.caption)
                                                            .foregroundStyle(theme.subtleInk)
                                                            .lineLimit(1)
                                                            .minimumScaleFactor(0.86)
                                                    }
                                                }
                                                Spacer(minLength: 4)
                                                YuckScoreBadge(score: record.score)
                                                YuckIconView(icon: .arrowRight, size: 12, color: theme.subtleInk)
                                            }
                                            .padding(.vertical, 8)
                                            if idx < recent.count - 1 {
                                                YuckDivider(leadingInset: 54)
                                            }
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
                .staggeredEntrance(2)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 108)
        }
        .background(theme.canvas)
        .sheet(isPresented: $isReportsPresented) {
            PantryReportsView()
        }
    }

    private func demoSampleRow(_ facts: ProductFacts, tag: String) -> some View {
        let previewVerdict = ScoreReconciler.reconcile(
            verdict: ScoringEngine.scoreProduct(facts, profile: appState.profile),
            facts: facts
        )
        return Button {
            appState.openDemoProduct(facts, modelContext: modelContext, existingRecords: scans)
        } label: {
            YuckCard(padding: 11) {
                HStack(spacing: 12) {
                    ProductThumbView(
                        productName: facts.name,
                        categoryBucket: tag == "Beauty" ? "Skincare" : "",
                        isCosmetic: facts.category == .cosmetic,
                        imageURL: facts.imageURL,
                        size: 42
                    )
                    VStack(alignment: .leading, spacing: 2) {
                        Text(facts.name)
                            .font(YuckTypography.nunito(14.5, weight: .bold))
                            .foregroundStyle(theme.ink)
                            .lineLimit(2)
                            .minimumScaleFactor(0.9)
                            .fixedSize(horizontal: false, vertical: true)
                        HStack(spacing: 6) {
                            Text(tag)
                                .font(YuckTypography.nunito(10, weight: .bold))
                                .foregroundStyle(EmeraldPalette.deepForest)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(EmeraldPalette.mintWhisper.opacity(0.45))
                                .clipShape(Capsule())
                            Text(facts.brand)
                                .font(YuckTypography.caption)
                                .foregroundStyle(theme.subtleInk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.86)
                        }
                    }
                    Spacer()
                    YuckScoreBadge(score: previewVerdict.score)
                }
            }
        }
        .buttonStyle(TactilePressStyle())
    }

    private func gradeHeadline(for score: Int) -> String {
        if score >= 80 { return "Looking very clean" }
        if score >= 60 { return "Solid progress" }
        return "Room for clean swaps"
    }
}
