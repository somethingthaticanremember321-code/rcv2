import SwiftUI
import SwiftData

struct InspectableIngredient: Identifiable {
    let id = UUID()
    let name: String
    let subtitle: String
    let riskLevel: RiskLevel
    let regulatoryNote: String
}

struct ProductVerdictView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Bindable var record: ScanRecord
    @State private var inspectedItem: InspectableIngredient? = nil
    @State private var isSharePresented: Bool = false
    @State private var addedToast: String? = nil

    var body: some View {
        let facts = record.decodedFacts ?? ProductFacts(name: record.productName, brand: record.brand)
        let verdict = record.decodedVerdict ?? ScoringEngine.scoreProduct(facts, profile: appState.profile)

        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    // Blacklist Alert Banner
                    if !verdict.triggeredBlacklistMatches.isEmpty {
                        YuckCard(
                            background: theme.badBand,
                            cornerRadius: 18,
                            padding: 14,
                            borderColor: theme.badInk.opacity(0.35)
                        ) {
                            HStack(spacing: 12) {
                                YuckIconView(icon: .banBlacklist, size: 20, color: theme.badInk)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("On your personal avoid list")
                                        .font(YuckTypography.caption)
                                        .foregroundStyle(theme.badInk)
                                    Text("Contains: \(verdict.triggeredBlacklistMatches.joined(separator: ", "))")
                                        .font(YuckTypography.proseStrong)
                                        .foregroundStyle(theme.ink)
                                }
                            }
                        }
                    }

                    // Visual Product Hero Card (Product Imagery + Full Title + Animated Score Ring)
                    YuckCard(padding: 18) {
                        VStack(alignment: .leading, spacing: 16) {
                            HStack(alignment: .center, spacing: 14) {
                                ProductThumbView(
                                    productName: record.productName,
                                    categoryBucket: record.categoryBucket,
                                    isCosmetic: record.isCosmetic,
                                    imageURL: facts.imageURL,
                                    size: 78
                                )

                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 6) {
                                        Circle()
                                            .fill(theme.verdictColor(for: verdict.score))
                                            .frame(width: 8, height: 8)
                                        Text(appState.t(verdict.verdict.localizedKey))
                                            .font(YuckTypography.caption)
                                            .foregroundStyle(theme.verdictColor(for: verdict.score))
                                    }

                                    Text(record.productName)
                                        .font(YuckTypography.sectionHeadline)
                                        .foregroundStyle(theme.ink)
                                        .lineLimit(3)
                                        .fixedSize(horizontal: false, vertical: true)

                                    Text(record.brand.isEmpty ? record.categoryBucket : "\(record.brand) · \(record.categoryBucket)")
                                        .font(YuckTypography.proseSmall)
                                        .foregroundStyle(theme.subtleInk)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)

                                AnimatedScoreRing(score: verdict.score, size: 68, lineWidth: 7)
                            }

                            if let roast = verdict.roast, !roast.isEmpty {
                                Text(roast)
                                    .font(YuckTypography.proseStrong)
                                    .foregroundStyle(theme.ink)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 10)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(theme.softBand)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }

                            HStack(spacing: 10) {
                                actionPill(
                                    icon: .heartSave,
                                    label: record.isFavorite ? "Saved" : "Save",
                                    active: record.isFavorite
                                ) {
                                    record.isFavorite.toggle()
                                    try? modelContext.save()
                                }
                                actionPill(icon: .compareScale, label: "Compare") {
                                    appState.comparePrefillRecord = record
                                    appState.pendingPostDismissAction = .showScanner(.compare)
                                    dismiss()
                                }
                                actionPill(icon: .shareUp, label: "Share") {
                                    isSharePresented = true
                                }
                            }
                        }
                    }
                    .staggeredEntrance(0)

                    // Visual Quick Glance Tiles (Replaces long wall of prose)
                    let quickTiles = buildQuickTiles(facts: facts, verdict: verdict)
                    if !quickTiles.isEmpty {
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                            ForEach(quickTiles) { tile in
                                YuckCard(cornerRadius: 16, padding: 12) {
                                    HStack(spacing: 10) {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .fill(tile.color.opacity(0.14))
                                                .frame(width: 34, height: 34)
                                            YuckIconView(icon: tile.icon, size: 16, color: tile.color)
                                        }
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(tile.value)
                                                .font(YuckTypography.listTitle)
                                                .foregroundStyle(theme.ink)
                                                .lineLimit(1)
                                            Text(tile.label)
                                                .font(YuckTypography.caption)
                                                .foregroundStyle(theme.subtleInk)
                                                .lineLimit(1)
                                        }
                                        Spacer(minLength: 0)
                                    }
                                }
                            }
                        }
                        .staggeredEntrance(1)
                    }

                    // What to watch out for (Negatives)
                    if !verdict.negatives.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("What to watch out for")
                                    .font(YuckTypography.sectionHeadline)
                                    .foregroundStyle(theme.ink)
                                Spacer()
                                if !verdict.isCosmetic {
                                    Text("per 100 g")
                                        .font(YuckTypography.caption)
                                        .foregroundStyle(theme.subtleInk)
                                }
                            }
                            .padding(.horizontal, 4)

                            YuckCard(padding: 16) {
                                VStack(spacing: 0) {
                                    ForEach(Array(verdict.negatives.enumerated()), id: \.element.id) { idx, row in
                                        let dotColor = row.level == .bad ? theme.badInk : theme.warnInk
                                        let displayVal = row.id == "personal_blacklist" ? "Flagged" : row.valueText
                                        Button {
                                            inspectedItem = InspectableIngredient(
                                                name: row.detailItems.first ?? appState.t(row.labelKey),
                                                subtitle: row.detailItems.joined(separator: ", "),
                                                riskLevel: row.level == .bad ? .high : .moderate,
                                                regulatoryNote: AdditiveDatabase.getMetadata(for: row.detailItems.first ?? row.id)?.concern
                                                    ?? "Flagged based on your active ingredient preferences."
                                            )
                                        } label: {
                                            YuckListRow(
                                                leadingDotColor: dotColor,
                                                title: appState.t(row.labelKey),
                                                subtitle: row.detailItems.isEmpty ? nil : row.detailItems.prefix(3).joined(separator: ", "),
                                                showDivider: idx < verdict.negatives.count - 1
                                            ) {
                                                HStack(spacing: 6) {
                                                    Text(displayVal)
                                                        .font(YuckTypography.proseStrong)
                                                        .foregroundStyle(dotColor)
                                                    YuckIconView(icon: .arrowRight, size: 12, color: theme.subtleInk)
                                                }
                                            }
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                        .staggeredEntrance(2)
                    }

                    // What's good (Positives)
                    if !verdict.positives.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("What's good")
                                    .font(YuckTypography.sectionHeadline)
                                    .foregroundStyle(theme.ink)
                                Spacer()
                                if !verdict.isCosmetic {
                                    Text("per 100 g")
                                        .font(YuckTypography.caption)
                                        .foregroundStyle(theme.subtleInk)
                                }
                            }
                            .padding(.horizontal, 4)

                            YuckCard(padding: 16) {
                                VStack(spacing: 0) {
                                    ForEach(Array(verdict.positives.enumerated()), id: \.element.id) { idx, row in
                                        YuckListRow(
                                            leadingDotColor: EmeraldPalette.vibrant,
                                            title: appState.t(row.labelKey),
                                            subtitle: row.detailItems.isEmpty ? nil : row.detailItems.prefix(3).joined(separator: ", "),
                                            showDivider: idx < verdict.positives.count - 1
                                        ) {
                                            Text(row.valueText)
                                                .font(YuckTypography.proseStrong)
                                                .foregroundStyle(EmeraldPalette.vibrant)
                                        }
                                    }
                                }
                            }
                        }
                        .staggeredEntrance(3)
                    }

                    // Recommended Clean Swaps with Product Imagery
                    if !verdict.alternatives.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Cleaner swaps")
                                    .font(YuckTypography.sectionHeadline)
                                    .foregroundStyle(theme.ink)
                                Spacer()
                                FloatingSpotArt(name: "art_swap_upgrade_arrow", size: 36)
                            }
                            .padding(.horizontal, 4)

                            YuckCard(background: theme.mistBand.opacity(0.65), padding: 14) {
                                VStack(spacing: 0) {
                                    ForEach(Array(verdict.alternatives.enumerated()), id: \.element.id) { idx, alt in
                                        HStack(spacing: 12) {
                                            ProductThumbView(
                                                productName: alt.name,
                                                categoryBucket: record.categoryBucket,
                                                isCosmetic: record.isCosmetic,
                                                size: 44
                                            )
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(alt.name)
                                                    .font(YuckTypography.listTitle)
                                                    .foregroundStyle(theme.ink)
                                                    .lineLimit(2)
                                                Text("\(alt.brand) · \(alt.score)/100")
                                                    .font(YuckTypography.caption)
                                                    .foregroundStyle(EmeraldPalette.vibrant)
                                            }
                                            Spacer(minLength: 4)
                                            Button {
                                                withAnimation(YuckMotion.bouncy) {
                                                    addAlternativeToChecklist(alt)
                                                }
                                            } label: {
                                                Text("+ Save")
                                                    .font(YuckTypography.caption)
                                                    .foregroundStyle(.white)
                                                    .padding(.horizontal, 12)
                                                    .padding(.vertical, 7)
                                                    .background(EmeraldPalette.deepForest)
                                                    .clipShape(Capsule())
                                            }
                                            .buttonStyle(TactilePressStyle())
                                        }
                                        .padding(.vertical, 8)

                                        if idx < verdict.alternatives.count - 1 {
                                            YuckDivider(leadingInset: 56)
                                        }
                                    }

                                    if let addedToast {
                                        Text(addedToast)
                                            .font(YuckTypography.proseSmall)
                                            .foregroundStyle(EmeraldPalette.deepForest)
                                            .padding(.top, 10)
                                    }
                                }
                            }
                        }
                        .staggeredEntrance(4)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .background(theme.canvas)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: {
                        ZStack {
                            Circle().fill(theme.card).frame(width: 34, height: 34)
                            YuckIconView(icon: .closeCross, size: 14, color: theme.ink)
                        }
                    }
                }
            }
            .sheet(item: $inspectedItem) { item in
                IngredientInspectorSheet(item: item)
            }
            .sheet(isPresented: $isSharePresented) {
                EmeraldShareSheet(record: record, verdict: verdict)
            }
        }
    }

    private struct QuickMetricTile: Identifiable {
        let id: String
        let icon: YuckIcon
        let value: String
        let label: String
        let color: Color
    }

    private func buildQuickTiles(facts: ProductFacts, verdict: ProductVerdict) -> [QuickMetricTile] {
        var tiles: [QuickMetricTile] = []
        if facts.category == .cosmetic {
            let helpers = facts.cosmeticIngredients.filter { $0.concerns.contains(.helper) }.count
            let irritants = facts.cosmeticIngredients.filter { $0.risk >= .moderate }.count
            let hasFragrance = facts.cosmeticIngredients.contains { $0.concerns.contains(.fragrance) }
            let poreCloggers = facts.cosmeticIngredients.filter { $0.concerns.contains(.pores) }.count

            tiles.append(QuickMetricTile(id: "skin_soothe", icon: .cosmeticDrop, value: helpers > 0 ? "\(helpers) calming" : "Basic", label: "Barrier helpers", color: helpers > 0 ? EmeraldPalette.vibrant : theme.subtleInk))
            tiles.append(QuickMetricTile(id: "fragrance", icon: .fragranceMist, value: hasFragrance ? "Perfumed" : "None", label: "Fragrance", color: hasFragrance ? theme.warnInk : EmeraldPalette.vibrant))
            tiles.append(QuickMetricTile(id: "pores", icon: .poreDot, value: poreCloggers == 0 ? "Non-clogging" : "\(poreCloggers) risky", label: "Pore safety", color: poreCloggers == 0 ? EmeraldPalette.vibrant : theme.warnInk))
            tiles.append(QuickMetricTile(id: "irritants", icon: .shieldCheck, value: irritants == 0 ? "Clean" : "\(irritants) flagged", label: "Harsh actives", color: irritants == 0 ? EmeraldPalette.vibrant : theme.badInk))
        } else {
            if let sugar = facts.nutrition?.sugarG {
                tiles.append(QuickMetricTile(id: "sugar", icon: .sugarCube, value: String(format: "%.1f g", sugar), label: "Sugar / 100 g", color: sugar > 12 ? theme.badInk : (sugar > 5 ? theme.warnInk : EmeraldPalette.vibrant)))
            }
            if let kcal = facts.nutrition?.kcal {
                tiles.append(QuickMetricTile(id: "kcal", icon: .flameEnergy, value: "\(Int(kcal.rounded())) kcal", label: "Energy / 100 g", color: kcal > 400 ? theme.warnInk : EmeraldPalette.vibrant))
            }
            tiles.append(QuickMetricTile(
                id: "additives",
                icon: .flaskToxin,
                value: facts.additives.isEmpty ? "Zero" : "\(facts.additives.count) found",
                label: "Additives",
                color: facts.additives.isEmpty ? EmeraldPalette.vibrant : theme.badInk
            ))
            if let fib = facts.nutrition?.fiberG, fib >= 2 {
                tiles.append(QuickMetricTile(id: "fiber", icon: .fiberWheat, value: String(format: "%.1f g", fib), label: "Fiber / 100 g", color: EmeraldPalette.vibrant))
            } else {
                let hasSeed = ScoringEngine.detectSeedOils(ingredients: facts.ingredientsText, productName: facts.name)
                tiles.append(QuickMetricTile(
                    id: "oils",
                    icon: .seedOilDrop,
                    value: hasSeed ? "Seed oils" : "Clean oils",
                    label: "Oil quality",
                    color: hasSeed ? theme.badInk : EmeraldPalette.vibrant
                ))
            }
        }
        return Array(tiles.prefix(4))
    }

    private func actionPill(icon: YuckIcon, label: String, active: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                YuckIconView(icon: icon, size: 14, color: active ? .white : theme.interactiveTint)
                Text(label)
                    .font(YuckTypography.caption)
                    .foregroundStyle(active ? .white : theme.ink)
            }
            .frame(maxWidth: .infinity, minHeight: 38)
            .background(active ? EmeraldPalette.vibrant : theme.softBand)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(TactilePressStyle())
    }

    private func addAlternativeToChecklist(_ alt: Alternative) {
        let upg = UpgradeChecklistItem(
            poorScanId: record.id,
            poorProductName: record.productName,
            poorBrand: record.brand,
            poorScore: record.score,
            cleanSwapName: alt.name,
            cleanSwapBrand: alt.brand,
            cleanSwapScore: alt.score,
            swapReason: alt.reason ?? "Cleaner alternative from Verdict",
            categoryBucket: record.categoryBucket
        )
        let shop = ShoppingListItem(
            name: alt.name,
            brand: alt.brand,
            expectedScore: alt.score,
            categoryBucket: record.categoryBucket
        )
        modelContext.insert(upg)
        modelContext.insert(shop)
        try? modelContext.save()
        addedToast = "Added \(alt.name) to Swaps & Grocery List ✓"
    }
}
