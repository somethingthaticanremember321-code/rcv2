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
                // Crisp Minimal Header (Pure white/black + Yuka leaf green tag)
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Yuck!")
                            .font(YuckTypography.screenTitle)
                            .foregroundStyle(theme.ink)
                        Text("Food & Cosmetics")
                            .font(YuckTypography.caption)
                            .foregroundStyle(theme.subtleInk)
                    }

                    Spacer()

                    Button {
                        if !appState.isPro {
                            appState.isPaywallPresented = true
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(appState.isPro ? EmeraldPalette.vibrant : EmeraldPalette.scorePoor)
                                .frame(width: 7, height: 7)
                            Text(appState.isPro ? appState.t("pro_member") : "\(appState.remainingFreeScans) free scans")
                                .font(YuckTypography.caption)
                                .foregroundStyle(theme.ink)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(theme.card)
                        .clipShape(Capsule())
                        .overlay {
                            Capsule().stroke(theme.hairline, lineWidth: 0.75)
                        }
                    }
                    .buttonStyle(TactilePressStyle())
                }
                .padding(.top, 4)

                // Clean Yuka-Style Search Trigger Bar
                Button {
                    appState.isSearchSheetPresented = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(theme.subtleInk)
                        Text("Search any food or cosmetic...")
                            .font(YuckTypography.prose)
                            .foregroundStyle(theme.subtleInk)
                        Spacer()
                        Image(systemName: "barcode.viewfinder")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(EmeraldPalette.vibrant)
                    }
                    .padding(.horizontal, 16)
                    .frame(height: 48)
                    .background(theme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(theme.hairline, lineWidth: 0.75)
                    }
                }
                .buttonStyle(TactilePressStyle())

                // Two Crisp Equal Action Buttons: Scan Barcode & Scan Label
                HStack(spacing: 10) {
                    Button {
                        appState.openScanner(mode: .barcode)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "barcode.viewfinder")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundStyle(.white)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Scan Barcode")
                                    .font(YuckTypography.nunito(15, weight: .bold))
                                    .foregroundStyle(.white)
                                Text("Instant score")
                                    .font(YuckTypography.nunito(11.5, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.85))
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity)
                        .background(EmeraldPalette.vibrant)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(TactilePressStyle())

                    Button {
                        appState.openScanner(mode: .label)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "doc.text.viewfinder")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundStyle(theme.ink)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Scan Label")
                                    .font(YuckTypography.nunito(15, weight: .bold))
                                    .foregroundStyle(theme.ink)
                                Text("Nutrition or INCI")
                                    .font(YuckTypography.nunito(11.5, weight: .medium))
                                    .foregroundStyle(theme.subtleInk)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity)
                        .background(theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(theme.hairline, lineWidth: 0.75)
                        }
                    }
                    .buttonStyle(TactilePressStyle())
                }

                // Pure White Routine Summary Card (Zero dark green gradient box!)
                let foodCount = scans.filter { !$0.isCosmetic }.count
                let beautyCount = scans.filter { $0.isCosmetic }.count

                Button {
                    isReportsPresented = true
                } label: {
                    YuckCard(padding: 15) {
                        HStack(spacing: 14) {
                            if scans.isEmpty {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(theme.mistBand)
                                        .frame(width: 48, height: 48)
                                    Image(systemName: "chart.bar.fill")
                                        .font(.system(size: 20, weight: .semibold))
                                        .foregroundStyle(EmeraldPalette.vibrant)
                                }
                            } else {
                                AnimatedScoreRing(
                                    score: pantryGrade.averageScore,
                                    size: 54,
                                    lineWidth: 5.5,
                                    trackColor: theme.softBand,
                                    textColor: theme.ink
                                )
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                Text(scans.isEmpty ? "Your Weekly Summary" : "Average Score · Grade \(pantryGrade.letterGrade)")
                                    .font(YuckTypography.subheadline)
                                    .foregroundStyle(theme.ink)
                                    .fixedSize(horizontal: false, vertical: true)

                                Text(
                                    scans.isEmpty
                                        ? "Scan foods & skincare to track your ingredients."
                                        : "\(foodCount) food · \(beautyCount) beauty · \(pendingUpgrades.count) clean \(pendingUpgrades.count == 1 ? "swap" : "swaps")"
                                )
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(theme.subtleInk)
                                .fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            Image(systemName: "chevron.right")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(theme.subtleInk)
                        }
                    }
                }
                .buttonStyle(TactilePressStyle())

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
                        YuckCard(padding: 14) {
                            VStack(spacing: 0) {
                                demoSampleRow(DemoProducts.demoPoorSnackFacts, tag: "Food", showDivider: true)
                                demoSampleRow(DemoProducts.demoCosmeticFacts, tag: "Beauty", showDivider: true)
                                demoSampleRow(DemoProducts.demoPoorCosmeticFacts, tag: "Beauty", showDivider: false)
                            }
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
                                                        .font(YuckTypography.nunito(14.5, weight: .bold))
                                                        .foregroundStyle(theme.ink)
                                                        .lineLimit(2)
                                                        .minimumScaleFactor(0.88)
                                                        .fixedSize(horizontal: false, vertical: true)
                                                    Text("\(record.isCosmetic ? "Beauty" : "Food") · \(record.brand.isEmpty ? record.categoryBucket : record.brand)")
                                                        .font(YuckTypography.caption)
                                                        .foregroundStyle(theme.subtleInk)
                                                        .lineLimit(1)
                                                        .minimumScaleFactor(0.86)
                                                }
                                                Spacer(minLength: 4)
                                                YuckScoreBadge(score: record.score)
                                                Image(systemName: "chevron.right")
                                                    .font(.system(size: 12, weight: .semibold))
                                                    .foregroundStyle(theme.subtleInk)
                                            }
                                            .padding(.vertical, 8)
                                            if idx < recent.count - 1 {
                                                YuckDivider(leadingInset: 56)
                                            }
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 108)
        }
        .background(theme.canvas)
        .sheet(isPresented: $isReportsPresented) {
            PantryReportsView()
        }
    }

    private func demoSampleRow(_ facts: ProductFacts, tag: String, showDivider: Bool) -> some View {
        let previewVerdict = ScoreReconciler.reconcile(
            verdict: ScoringEngine.scoreProduct(facts, profile: appState.profile),
            facts: facts
        )
        return Button {
            appState.openDemoProduct(facts, modelContext: modelContext, existingRecords: scans)
        } label: {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    ProductThumbView(
                        productName: facts.name,
                        categoryBucket: tag == "Beauty" ? "Skincare" : "",
                        isCosmetic: facts.category == .cosmetic,
                        imageURL: facts.imageURL,
                        size: 44
                    )
                    VStack(alignment: .leading, spacing: 2) {
                        Text(facts.name)
                            .font(YuckTypography.nunito(15, weight: .bold))
                            .foregroundStyle(theme.ink)
                            .lineLimit(2)
                            .minimumScaleFactor(0.9)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("\(tag) · \(facts.brand)")
                            .font(YuckTypography.caption)
                            .foregroundStyle(theme.subtleInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.86)
                    }
                    Spacer(minLength: 4)
                    YuckScoreBadge(score: previewVerdict.score)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(theme.subtleInk)
                }
                .padding(.vertical, 9)

                if showDivider {
                    YuckDivider(leadingInset: 56)
                }
            }
        }
        .buttonStyle(.plain)
    }
}
