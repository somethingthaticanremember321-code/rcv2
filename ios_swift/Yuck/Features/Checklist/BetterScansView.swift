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
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Clean Swaps")
                            .font(YuckTypography.screenTitle)
                            .foregroundStyle(theme.ink)
                        Text("Upgrade low-scoring items at a glance.")
                            .font(YuckTypography.proseSmall)
                            .foregroundStyle(theme.subtleInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 8)
                    FloatingSpotArt(name: "art_swap_winner_crown", size: 54)
                }

                SlidingSegmentControl(
                    options: [
                        (.upgrades, appState.t("checklist_upgrades")),
                        (.categories, appState.t("checklist_categories")),
                        (.shopping, appState.t("checklist_shopping")),
                    ],
                    selection: $segment
                )
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 12)

            ScrollView(showsIndicators: false) {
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

        return VStack(alignment: .leading, spacing: 16) {
            if upgrades.isEmpty {
                YuckCard(padding: 22) {
                    VStack(spacing: 14) {
                        FloatingSpotArt(name: "art_empty_checklist_sprout", size: 108, breathing: true)
                        Text("No swaps queued yet")
                            .font(YuckTypography.sectionHeadline)
                            .foregroundStyle(theme.ink)
                        Text("Whenever you scan an item below 50/100, we pair it with an 80+ cleaner alternative here.")
                            .font(YuckTypography.prose)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(theme.subtleInk)
                        YuckPrimaryButton(title: "Scan First Item", icon: .scanFrame) {
                            appState.openScanner(mode: .barcode)
                        }
                    }
                }
            } else {
                if !pending.isEmpty {
                    Text("To try next (\(pending.count))")
                        .font(YuckTypography.sectionHeadline)
                        .foregroundStyle(theme.ink)

                    YuckCard(padding: 16) {
                        VStack(spacing: 0) {
                            ForEach(Array(pending.enumerated()), id: \.element.id) { idx, item in
                                upgradeRow(item, showDivider: idx < pending.count - 1)
                            }
                        }
                    }
                }

                if !done.isEmpty {
                    Text("Swapped (\(done.count))")
                        .font(YuckTypography.sectionHeadline)
                        .foregroundStyle(theme.ink)

                    YuckCard(padding: 16) {
                        VStack(spacing: 0) {
                            ForEach(Array(done.enumerated()), id: \.element.id) { idx, item in
                                upgradeRow(item, showDivider: idx < done.count - 1)
                            }
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 108)
    }

    private func upgradeRow(_ item: UpgradeChecklistItem, showDivider: Bool) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                ProductThumbView(
                    productName: item.cleanSwapName,
                    categoryBucket: item.categoryBucket,
                    isCosmetic: item.categoryBucket == "Skincare" || item.categoryBucket == "Haircare" || item.categoryBucket == "Body",
                    size: 42
                )
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.cleanSwapName)
                        .font(YuckTypography.nunito(15, weight: .bold))
                        .foregroundStyle(theme.ink)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Replaces \(item.poorProductName) · \(item.poorScore) → \(item.cleanSwapScore)")
                        .font(YuckTypography.proseSmall)
                        .foregroundStyle(theme.subtleInk)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 6) {
                    Button {
                        hapticCount += 1
                        withAnimation(YuckMotion.bouncy) {
                            item.isCompleted.toggle()
                            item.completedAt = item.isCompleted ? Date() : nil
                            try? modelContext.save()
                        }
                        ReviewPromptManager.requestIfDelighted(completedUpgrades: upgrades.filter(\.isCompleted).count, totalScans: scans.count)
                    } label: {
                        BotanicalCheckCircle(checked: item.isCompleted)
                    }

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
                        Text("+ List")
                            .font(YuckTypography.caption)
                            .foregroundStyle(theme.interactiveTint)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(theme.softBand)
                            .clipShape(Capsule())
                    }
                    .accessibilityLabel("Add to shopping list")
                }
            }
            .padding(.vertical, 10)

            if showDivider {
                YuckDivider(leadingInset: 58)
            }
        }
    }

    private var categoriesSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            if ladders.isEmpty {
                YuckCard(padding: 20) {
                    Text("Scan products in any aisle to see how they rank from cleanest to worst.")
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.subtleInk)
                }
            } else {
                ForEach(ladders) { ladder in
                    YuckCard(padding: 16) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 12) {
                                FloatingSpotArt(name: ladder.artworkName, size: 46)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(ladder.categoryBucket)
                                        .font(YuckTypography.caption)
                                        .foregroundStyle(EmeraldPalette.vibrant)
                                    Text("Best: \(ladder.bestScan.productName)")
                                        .font(YuckTypography.subheadline)
                                        .foregroundStyle(theme.ink)
                                }
                                Spacer()
                                YuckIconView(icon: .crownWinner, size: 18, color: EmeraldPalette.vibrant)
                            }

                            YuckDivider()

                            ForEach(Array(ladder.rankedEntries.enumerated()), id: \.element.id) { idx, entry in
                                YuckListRow(
                                    leadingDotColor: theme.verdictColor(for: entry.score),
                                    title: entry.productName,
                                    subtitle: entry.isBestInCategory ? "Cleanest in category" : "\(entry.pointsBehindBest) pts behind best",
                                    showDivider: idx < ladder.rankedEntries.count - 1
                                ) {
                                    YuckScoreBadge(score: entry.score)
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 24)
    }

    private var shoppingSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            if shoppingList.isEmpty {
                YuckCard(padding: 22) {
                    VStack(spacing: 12) {
                        FloatingSpotArt(name: "art_swap_basket_clean", size: 96)
                        Text("Your grocery list is empty")
                            .font(YuckTypography.sectionHeadline)
                            .foregroundStyle(theme.ink)
                        Text("Tap + on any Clean Swap to save healthier picks for your next store trip.")
                            .font(YuckTypography.prose)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(theme.subtleInk)
                    }
                }
            } else {
                YuckCard(padding: 16) {
                    VStack(spacing: 0) {
                        ForEach(Array(shoppingList.enumerated()), id: \.element.id) { idx, item in
                            YuckListRow(
                                leadingDotColor: EmeraldPalette.vibrant,
                                title: item.name,
                                subtitle: "\(item.brand) · Score \(item.expectedScore)",
                                showDivider: idx < shoppingList.count - 1
                            ) {
                                HStack(spacing: 8) {
                                    Button {
                                        hapticCount += 1
                                        withAnimation(YuckMotion.bouncy) {
                                            item.isPurchased.toggle()
                                            try? modelContext.save()
                                        }
                                    } label: {
                                        BotanicalCheckCircle(checked: item.isPurchased)
                                    }

                                    Button {
                                        modelContext.delete(item)
                                        try? modelContext.save()
                                    } label: {
                                        YuckIconView(icon: .trashBin, size: 16, color: theme.subtleInk)
                                            .frame(width: 30, height: 30)
                                    }
                                    .accessibilityLabel("Remove from shopping list")
                                }
                            }
                            .opacity(item.isPurchased ? 0.52 : 1.0)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 24)
    }
}
