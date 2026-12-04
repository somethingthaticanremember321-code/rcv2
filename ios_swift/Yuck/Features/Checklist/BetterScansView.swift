import SwiftUI
import SwiftData

enum ChecklistSegment: Hashable {
    case upgrades
    case categories
    case shopping
}

struct BetterScansView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \ScanRecord.scannedAt, order: .reverse) private var scans: [ScanRecord]
    @Query(sort: \UpgradeChecklistItem.createdAt, order: .reverse) private var upgrades: [UpgradeChecklistItem]
    @Query(sort: \ShoppingListItem.addedAt, order: .reverse) private var shoppingList: [ShoppingListItem]

    @State private var segment: ChecklistSegment = .upgrades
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

    private var ladders: [CategoryLadder] {
        BetterScansEngine.buildCategoryLadders(from: snapshots)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top Editorial Header
            EditorialBand(background: theme.softBand, verticalPadding: 18) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("BETTER SCANS CHECKLIST")
                            .editorialEyebrow(EmeraldPalette.vibrant)
                        Text("Know which swaps win.")
                            .font(YuckTypography.editorialDisplay)
                            .foregroundStyle(theme.ink)
                    }
                    Spacer()
                    EditorialSpotArt(name: "art_swap_winner_crown", size: 68)
                }

                Spacer().frame(height: 12)
                EditorialSegmentedRail(
                    options: [
                        (.upgrades, appState.t("checklist_upgrades")),
                        (.categories, appState.t("checklist_categories")),
                        (.shopping, appState.t("checklist_shopping")),
                    ],
                    selection: $segment
                )
            }

            ScrollView {
                switch segment {
                case .upgrades:
                    upgradesSection
                case .categories:
                    categoriesSection
                case .shopping:
                    shoppingSection
                }
            }
        }
        .background(theme.canvas)
        .sensoryFeedback(.success, trigger: hapticCount)
    }

    private var upgradesSection: some View {
        let pending = upgrades.filter { !$0.isCompleted }
        let done = upgrades.filter { $0.isCompleted }

        return VStack(alignment: .leading, spacing: 0) {
            if upgrades.isEmpty {
                EditorialBand(background: theme.canvas, verticalPadding: 36) {
                    VStack(alignment: .leading, spacing: 14) {
                        EditorialSpotArt(name: "art_empty_checklist_sprout", size: 112)
                        Text("Your Upgrade Checklist is Empty")
                            .font(YuckTypography.sectionHeadline)
                            .foregroundStyle(theme.ink)
                        Text("Whenever you scan a product under 50/100, Yuck automatically pairs it with an 80+ Clean Upgrade so you know exactly what to buy instead.")
                            .font(YuckTypography.prose)
                            .foregroundStyle(theme.subtleInk)
                        EditorialPrimaryButton(title: "Scan First Item", icon: .scanFrame) {
                            appState.openScanner(mode: .barcode)
                        }
                    }
                }
            } else {
                if !pending.isEmpty {
                    Text("PENDING SWAPS (\(pending.count))")
                        .editorialEyebrow(theme.warnInk)
                        .padding(.horizontal, 22)
                        .padding(.top, 20)

                    ForEach(pending) { item in
                        upgradeRow(item)
                            .padding(.horizontal, 22)
                    }
                }

                if !done.isEmpty {
                    Text("COMPLETED UPGRADES (\(done.count))")
                        .editorialEyebrow(EmeraldPalette.vibrant)
                        .padding(.horizontal, 22)
                        .padding(.top, 24)

                    ForEach(done) { item in
                        upgradeRow(item)
                            .padding(.horizontal, 22)
                            .background(theme.softBand.opacity(0.65))
                    }
                }
            }
        }
        .padding(.bottom, 30)
    }

    private func upgradeRow(_ item: UpgradeChecklistItem) -> some View {
        AccentRailRow(
            railColor: item.isCompleted ? EmeraldPalette.vibrant : theme.warnInk,
            eyebrow: "\(item.categoryBucket.uppercased()) · \(item.poorScore) → \(item.cleanSwapScore) (+\(item.scoreDelta) PTS)",
            title: item.cleanSwapName,
            subtitle: "Replace: \(item.poorProductName) — \(item.swapReason)"
        ) {
            HStack(spacing: 10) {
                Button {
                    let entry = ShoppingListItem(
                        name: item.cleanSwapName,
                        brand: item.cleanSwapBrand,
                        expectedScore: item.cleanSwapScore,
                        categoryBucket: item.categoryBucket
                    )
                    modelContext.insert(entry)
                    try? modelContext.save()
                    hapticCount += 1
                } label: {
                    YuckIconView(icon: .plusAdd, size: 17, color: theme.subtleInk)
                        .frame(width: 36, height: 36)
                }
                .accessibilityLabel("Add to shopping list")

                Button {
                    hapticCount += 1
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                        item.isCompleted.toggle()
                        item.completedAt = item.isCompleted ? Date() : nil
                        try? modelContext.save()
                    }
                    ReviewPromptManager.requestIfDelighted(completedUpgrades: upgrades.filter(\.isCompleted).count, totalScans: scans.count)
                } label: {
                    BotanicalCheckCircle(checked: item.isCompleted)
                        .frame(width: 40, height: 40)
                }
            }
        }
    }

    private var categoriesSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            if ladders.isEmpty {
                EditorialBand(background: theme.canvas, verticalPadding: 36) {
                    Text("Scan products in any category to unlock ranked comparisons showing which scan is cleanest.")
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.subtleInk)
                }
            } else {
                ForEach(ladders) { ladder in
                    VStack(alignment: .leading, spacing: 8) {
                        EditorialBand(background: theme.softBand, verticalPadding: 14) {
                            HStack(spacing: 12) {
                                EditorialSpotArt(name: ladder.artworkName, size: 46)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(ladder.categoryBucket.uppercased())
                                        .editorialEyebrow(EmeraldPalette.vibrant)
                                    Text("Best Scan: \(ladder.bestScan.productName)")
                                        .font(YuckTypography.subheadline)
                                        .foregroundStyle(theme.ink)
                                }
                                Spacer()
                                YuckIconView(icon: .crownWinner, size: 20, color: EmeraldPalette.vibrant)
                            }
                        }

                        ForEach(ladder.rankedEntries) { entry in
                            AccentRailRow(
                                railColor: entry.isBestInCategory ? EmeraldPalette.vibrant : theme.verdictColor(for: entry.score),
                                eyebrow: entry.isBestInCategory ? "#1 CLEANEST WINNER" : "-\(entry.pointsBehindBest) PTS BEHIND BEST",
                                title: entry.productName,
                                subtitle: entry.brand.isEmpty ? nil : entry.brand
                            ) {
                                HStack(spacing: 6) {
                                    if entry.isBestInCategory {
                                        YuckIconView(icon: .crownWinner, size: 15, color: EmeraldPalette.vibrant)
                                    }
                                    Text("\(entry.score)")
                                        .font(YuckTypography.tabularNumber)
                                        .foregroundStyle(theme.verdictColor(for: entry.score))
                                }
                            }
                            .padding(.horizontal, 22)
                        }
                    }
                }
            }
        }
        .padding(.bottom, 30)
    }

    private var shoppingSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            if shoppingList.isEmpty {
                EditorialBand(background: theme.canvas, verticalPadding: 36) {
                    VStack(alignment: .leading, spacing: 10) {
                        EditorialSpotArt(name: "art_swap_basket_clean", size: 104)
                        Text("Clean Shopping List is Empty")
                            .font(YuckTypography.sectionHeadline)
                            .foregroundStyle(theme.ink)
                        Text("Tap + on any Clean Swap from your Upgrades tab or Product Verdict to build a clean grocery/skincare run.")
                            .font(YuckTypography.prose)
                            .foregroundStyle(theme.subtleInk)
                    }
                }
            } else {
                ForEach(shoppingList) { item in
                    AccentRailRow(
                        railColor: item.isPurchased ? EmeraldPalette.vibrant : theme.deep,
                        eyebrow: "\(item.categoryBucket.uppercased()) · SCORE \(item.expectedScore)",
                        title: item.name,
                        subtitle: item.brand
                    ) {
                        HStack(spacing: 10) {
                            Button {
                                hapticCount += 1
                                item.isPurchased.toggle()
                                try? modelContext.save()
                            } label: {
                                BotanicalCheckCircle(checked: item.isPurchased)
                                    .frame(width: 34, height: 34)
                            }
                            .buttonStyle(.plain)

                            Button {
                                modelContext.delete(item)
                                try? modelContext.save()
                            } label: {
                                YuckIconView(icon: .trashBin, size: 16, color: theme.subtleInk)
                                    .frame(width: 34, height: 34)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Remove from shopping list")
                        }
                    }
                    .padding(.horizontal, 22)
                    .opacity(item.isPurchased ? 0.55 : 1.0)
                }
            }
        }
        .padding(.bottom, 30)
    }
}
