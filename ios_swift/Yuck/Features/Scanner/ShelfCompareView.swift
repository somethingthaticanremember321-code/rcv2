import SwiftUI
import SwiftData

struct ShelfCompareView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \ScanRecord.scannedAt, order: .reverse) private var scans: [ScanRecord]

    @State private var leftRecord: ScanRecord? = nil
    @State private var rightRecord: ScanRecord? = nil
    @State private var savedBanner: Bool = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                YuckCard(padding: 18) {
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Compare two products")
                                .font(YuckTypography.sectionHeadline)
                                .foregroundStyle(theme.ink)
                            Text("Pick any two scanned items to see which one is cleaner.")
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(theme.subtleInk)
                        }
                        Spacer()
                        ZStack {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(theme.softBand)
                                .frame(width: 48, height: 48)
                            Image(systemName: "scale.3d")
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(EmeraldPalette.vibrant)
                        }
                    }
                }

                HStack(alignment: .top, spacing: 12) {
                    slotSelector(title: "Option A", selected: $leftRecord)
                    slotSelector(title: "Option B", selected: $rightRecord)
                }

                if let left = leftRecord, let right = rightRecord {
                    let winner = left.score >= right.score ? left : right
                    let loser = left.score >= right.score ? right : left
                    let delta = abs(left.score - right.score)

                    HStack(spacing: 14) {
                        AnimatedScoreRing(
                            score: winner.score,
                            size: 68,
                            lineWidth: 7,
                            trackColor: .white.opacity(0.2),
                            textColor: .white,
                            ringColorOverride: EmeraldPalette.mintWhisper
                        )
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Cleaner choice · +\(delta) pts")
                                .font(YuckTypography.caption)
                                .foregroundStyle(EmeraldPalette.mintWhisper)
                            Text(winner.productName)
                                .font(YuckTypography.sectionHeadline)
                                .foregroundStyle(.white)
                                .lineLimit(2)
                            Text("\(winner.score)/100 vs \(loser.productName) (\(loser.score)/100)")
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(.white.opacity(0.84))
                        }
                        Spacer()
                    }
                    .padding(18)
                    .background(EmeraldPalette.deepForest)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

                    if !appState.isPro {
                        YuckCard(padding: 18) {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Unlock Side-by-Side Comparison")
                                    .font(YuckTypography.sectionHeadline)
                                    .foregroundStyle(theme.ink)
                                Text("Compare sugar, additives, and clean swaps between any two products.")
                                    .font(YuckTypography.proseSmall)
                                    .foregroundStyle(theme.subtleInk)
                                YuckPrimaryButton(title: "Try 3 Days Free", sfSymbol: "arrow.right") {
                                    appState.isCompareSheetPresented = false
                                    appState.presentPaywall()
                                }
                            }
                        }
                    } else {
                        YuckCard(padding: 16) {
                            VStack(spacing: 0) {
                                compareRow("Score", left: "\(left.score)/100", right: "\(right.score)/100")
                                compareRow("Category", left: left.categoryBucket, right: right.categoryBucket)
                                compareRow("Additives", left: "\(left.decodedFacts?.additives.count ?? 0)", right: "\(right.decodedFacts?.additives.count ?? 0)")
                                compareRow("Sugar / 100g", left: fmtSugar(left), right: fmtSugar(right), showDivider: false)
                            }
                        }

                        YuckPrimaryButton(
                            title: savedBanner ? "Saved to Your Swaps ✓" : "Save \(winner.productName) as Clean Swap",
                            icon: .checklistSprout
                        ) {
                            saveComparisonSwap(winner: winner, loser: loser)
                        }
                    }
                } else if scans.count < 2 {
                    YuckCard(padding: 18) {
                        Text("Scan at least 2 products first to compare them side by side.")
                            .font(YuckTypography.prose)
                            .foregroundStyle(theme.subtleInk)
                    }
                }
            }
            .padding(20)
            .padding(.bottom, 24)
        }
        .onAppear {
            if leftRecord == nil {
                leftRecord = appState.comparePrefillRecord ?? scans.first
            }
            if rightRecord == nil, scans.count > 1 {
                rightRecord = scans.first(where: { $0.id != leftRecord?.id })
            }
        }
    }

    private func slotSelector(title: String, selected: Binding<ScanRecord?>) -> some View {
        Menu {
            ForEach(scans) { rec in
                Button("\(rec.productName) (\(rec.score))") {
                    selected.wrappedValue = rec
                }
            }
        } label: {
            YuckCard(padding: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(title)
                        .font(YuckTypography.caption)
                        .foregroundStyle(theme.subtleInk)
                    if let s = selected.wrappedValue {
                        HStack(spacing: 8) {
                            ProductThumbView(
                                productName: s.productName,
                                categoryBucket: s.categoryBucket,
                                isCosmetic: s.isCosmetic,
                                imageURL: s.decodedFacts?.imageURL,
                                size: 38
                            )
                            YuckScoreBadge(score: s.score)
                        }
                    }
                    Text(selected.wrappedValue?.productName ?? "Choose item")
                        .font(YuckTypography.listTitle)
                        .foregroundStyle(theme.ink)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func compareRow(_ label: String, left: String, right: String, showDivider: Bool = true) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(label)
                    .font(YuckTypography.proseSmall)
                    .foregroundStyle(theme.subtleInk)
                    .frame(width: 96, alignment: .leading)
                Text(left)
                    .font(YuckTypography.proseStrong)
                    .foregroundStyle(theme.ink)
                    .frame(maxWidth: .infinity, alignment: .center)
                Text(right)
                    .font(YuckTypography.proseStrong)
                    .foregroundStyle(theme.ink)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .padding(.vertical, 12)
            if showDivider { YuckDivider() }
        }
    }

    private func fmtSugar(_ r: ScanRecord) -> String {
        guard let s = r.decodedFacts?.nutrition?.sugarG else { return "—" }
        return String(format: "%.1f g", s)
    }

    private func saveComparisonSwap(winner: ScanRecord, loser: ScanRecord) {
        guard winner.id != loser.id else { return }
        let item = UpgradeChecklistItem(
            poorScanId: loser.id,
            poorProductName: loser.productName,
            poorBrand: loser.brand,
            poorScore: loser.score,
            cleanSwapName: winner.productName,
            cleanSwapBrand: winner.brand,
            cleanSwapScore: winner.score,
            swapReason: "Shelf compare winner (+\(winner.score - loser.score) pts cleaner).",
            categoryBucket: winner.categoryBucket
        )
        modelContext.insert(item)
        try? modelContext.save()
        savedBanner = true
    }
}
