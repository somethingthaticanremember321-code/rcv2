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

                    // Yuka-style Rounded Hero Verdict Card
                    YuckCard(padding: 20) {
                        VStack(alignment: .leading, spacing: 18) {
                            HStack(alignment: .center, spacing: 16) {
                                AnimatedScoreRing(score: verdict.score, size: 92, lineWidth: 9)

                                VStack(alignment: .leading, spacing: 5) {
                                    HStack(spacing: 6) {
                                        Circle()
                                            .fill(theme.verdictColor(for: verdict.score))
                                            .frame(width: 9, height: 9)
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
                            }

                            YuckDivider()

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

                    // Plain-English Summary Card
                    if !verdict.overview.isEmpty || (verdict.roast != nil && !verdict.roast!.isEmpty) {
                        YuckCard(padding: 18) {
                            VStack(alignment: .leading, spacing: 10) {
                                if let roast = verdict.roast, !roast.isEmpty {
                                    Text("\"\(roast)\"")
                                        .font(YuckTypography.subheadline)
                                        .foregroundStyle(theme.ink)
                                }

                                if !verdict.overview.isEmpty {
                                    Text(verdict.overview)
                                        .font(YuckTypography.prose)
                                        .foregroundStyle(theme.subtleInk)
                                }

                                if !verdict.keyTakeaways.isEmpty {
                                    YuckDivider().padding(.vertical, 2)
                                    ForEach(verdict.keyTakeaways, id: \.self) { point in
                                        HStack(alignment: .top, spacing: 8) {
                                            YuckIconView(icon: .botanicalLeaf, size: 14, color: EmeraldPalette.vibrant)
                                                .padding(.top, 3)
                                            Text(point)
                                                .font(YuckTypography.proseSmall)
                                                .foregroundStyle(theme.ink)
                                        }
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

                    // Body Impact (Plain English)
                    if !verdict.bodyEffects.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("How it affects you")
                                .font(YuckTypography.sectionHeadline)
                                .foregroundStyle(theme.ink)
                                .padding(.horizontal, 4)

                            YuckCard(padding: 16) {
                                VStack(spacing: 0) {
                                    ForEach(Array(verdict.bodyEffects.enumerated()), id: \.element.id) { idx, eff in
                                        let color = eff.level == .good ? EmeraldPalette.vibrant : (eff.level == .bad ? theme.badInk : theme.warnInk)
                                        YuckListRow(
                                            icon: YuckIcon(rawValue: eff.iconName) ?? .botanicalLeaf,
                                            iconTint: color,
                                            title: readableEffectTitle(eff.key),
                                            showDivider: idx < verdict.bodyEffects.count - 1
                                        ) { EmptyView() }
                                    }
                                }
                            }
                        }
                        .staggeredEntrance(4)
                    }

                    // Recommended Clean Swaps
                    if !verdict.alternatives.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Cleaner alternatives")
                                    .font(YuckTypography.sectionHeadline)
                                    .foregroundStyle(theme.ink)
                                Spacer()
                                FloatingSpotArt(name: "art_swap_upgrade_arrow", size: 40)
                            }
                            .padding(.horizontal, 4)

                            YuckCard(background: theme.mistBand.opacity(0.65), padding: 16) {
                                VStack(spacing: 0) {
                                    ForEach(Array(verdict.alternatives.enumerated()), id: \.element.id) { idx, alt in
                                        YuckListRow(
                                            leadingDotColor: EmeraldPalette.vibrant,
                                            title: alt.name,
                                            subtitle: "\(alt.brand) · Score \(alt.score)/100",
                                            showDivider: idx < verdict.alternatives.count - 1
                                        ) {
                                            Button {
                                                withAnimation(YuckMotion.bouncy) {
                                                    addAlternativeToChecklist(alt)
                                                }
                                            } label: {
                                                Text("+ Save swap")
                                                    .font(YuckTypography.caption)
                                                    .foregroundStyle(.white)
                                                    .padding(.horizontal, 12)
                                                    .padding(.vertical, 7)
                                                    .background(EmeraldPalette.deepForest)
                                                    .clipShape(Capsule())
                                            }
                                            .buttonStyle(TactilePressStyle())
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
                        .staggeredEntrance(5)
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

    private func actionPill(icon: YuckIcon, label: String, active: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                YuckIconView(icon: icon, size: 14, color: active ? .white : EmeraldPalette.deepForest)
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
        addedToast = "Added \(alt.name) to your Swaps & Grocery List ✓"
    }

    private func readableEffectTitle(_ key: String) -> String {
        switch key {
        case "effect_sugar_spike":     return "Can cause a quick blood sugar spike"
        case "effect_steady_energy":   return "Supports steady, balanced energy"
        case "effect_sat_fat":         return "High in saturated fat"
        case "effect_salt":            return "High in salt / sodium"
        case "effect_protein":         return "Good source of filling protein"
        case "effect_emulsifier_gut":  return "Contains gums & thickeners that may bother digestion"
        case "effect_seed_oil_inflam": return "Made with refined seed oils"
        case "effect_ultra_processed": return "Heavily processed recipe"
        case "effect_skin_hormone":    return "Contains hormone-questionable skincare ingredients"
        case "effect_skin_pores":      return "Includes pore-clogging ingredients"
        case "effect_skin_fragrance":  return "Contains added synthetic fragrance"
        case "effect_skin_barrier":    return "Has gentle skin-barrier support ingredients"
        default:                       return key
        }
    }
}
