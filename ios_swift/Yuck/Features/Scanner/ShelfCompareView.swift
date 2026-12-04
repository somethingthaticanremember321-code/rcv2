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
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                EditorialBand(background: theme.softBand) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("SIDE-BY-SIDE SHELF COMPARE")
                                .editorialEyebrow(EmeraldPalette.vibrant)
                            Text("Which product is cleaner?")
                                .font(YuckTypography.sectionHeadline)
                                .foregroundStyle(theme.ink)
                        }
                        Spacer()
                        EditorialSpotArt(name: "art_scan_compare_scale", size: 70)
                    }
                }

                // Pickers
                HStack(alignment: .top, spacing: 14) {
                    slotSelector(title: "PRODUCT A", selected: $leftRecord)
                    slotSelector(title: "PRODUCT B", selected: $rightRecord)
                }
                .padding(.horizontal, 22)

                if let left = leftRecord, let right = rightRecord {
                    let winner = left.score >= right.score ? left : right
                    let loser = left.score >= right.score ? right : left
                    let delta = abs(left.score - right.score)

                    EditorialBand(background: EmeraldPalette.deepForest) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("BETTER SCAN WINNER · +\(delta) PTS")
                                    .editorialEyebrow(EmeraldPalette.mintWhisper)
                                Text(winner.productName)
                                    .font(YuckTypography.sectionHeadline)
                                    .foregroundStyle(.white)
                                Text("\(winner.score)/100 beats \(loser.productName) (\(loser.score)/100)")
                                    .font(YuckTypography.proseSmall)
                                    .foregroundStyle(EmeraldPalette.mintWhisper)
                            }
                            Spacer()
                            YuckIconView(icon: .crownWinner, size: 28, color: EmeraldPalette.mintWhisper)
                        }
                    }

                    VStack(spacing: 0) {
                        compareRow("Score", left: "\(left.score)/100", right: "\(right.score)/100")
                        compareRow("Category", left: left.categoryBucket, right: right.categoryBucket)
                        compareRow("Additives", left: "\(left.decodedFacts?.additives.count ?? 0)", right: "\(right.decodedFacts?.additives.count ?? 0)")
                        compareRow("Sugar / 100g", left: fmtSugar(left), right: fmtSugar(right), showHairline: false)
                    }
                    .padding(.horizontal, 22)

                    EditorialPrimaryButton(
                        title: savedBanner ? "Saved Upgrade to Better-Scans ✓" : "Save Swap: Upgrade \(loser.productName) → \(winner.productName)",
                        icon: .checklistSprout
                    ) {
                        saveComparisonSwap(winner: winner, loser: loser)
                    }
                    .padding(.horizontal, 22)
                } else if scans.count < 2 {
                    Text("Scan or load at least 2 products first to compare them side by side.")
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.subtleInk)
                        .padding(.horizontal, 22)
                }
            }
            .padding(.bottom, 30)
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
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .editorialEyebrow(theme.subtleInk)
            Menu {
                ForEach(scans) { rec in
                    Button("\(rec.productName) (\(rec.score))") {
                        selected.wrappedValue = rec
                    }
                }
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(selected.wrappedValue?.productName ?? "Select Product")
                        .font(YuckTypography.listTitle)
                        .foregroundStyle(theme.ink)
                        .lineLimit(2)
                    if let s = selected.wrappedValue {
                        Text("\(s.score)/100")
                            .font(YuckTypography.tabularNumber)
                            .foregroundStyle(theme.verdictColor(for: s.score))
                    }
                    HairlineRule()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 8)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func compareRow(_ label: String, left: String, right: String, showHairline: Bool = true) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(label)
                    .editorialEyebrow(theme.subtleInk)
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
            .padding(.vertical, 14)
            if showHairline { HairlineRule() }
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
