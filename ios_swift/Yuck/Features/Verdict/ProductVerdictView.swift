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
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // Top Blacklist Alert Band if triggered
                    if !verdict.triggeredBlacklistMatches.isEmpty {
                        EditorialBand(background: theme.badBand, verticalPadding: 14) {
                            HStack(spacing: 12) {
                                YuckIconView(icon: .banBlacklist, size: 22, color: theme.badInk)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("PERSONAL BLACKLIST TRIGGERED")
                                        .editorialEyebrow(theme.badInk)
                                    Text("Contains: \(verdict.triggeredBlacklistMatches.joined(separator: ", "))")
                                        .font(YuckTypography.proseStrong)
                                        .foregroundStyle(theme.ink)
                                }
                            }
                        }
                    }

                    // Hero Verdict Band
                    EditorialBand(background: theme.verdictBand(for: verdict.score), verticalPadding: 24) {
                        HeroScoreLedger(
                            score: verdict.score,
                            eyebrow: "\(record.categoryBucket.uppercased()) · \(record.brand.isEmpty ? "VERDICT" : record.brand.uppercased())",
                            verdictTitle: appState.t(verdict.verdict.localizedKey),
                            subtitle: record.productName,
                            artworkName: verdict.verdict.artworkName
                        )

                        Spacer().frame(height: 16)
                        HStack(spacing: 16) {
                            actionLink(icon: .heartSave, label: record.isFavorite ? "Saved" : "Favorite") {
                                record.isFavorite.toggle()
                                try? modelContext.save()
                            }
                            actionLink(icon: .compareScale, label: "Compare") {
                                appState.comparePrefillRecord = record
                                appState.pendingPostDismissAction = .showScanner(.compare)
                                dismiss()
                            }
                            actionLink(icon: .shareUp, label: "Share") {
                                isSharePresented = true
                            }
                        }
                    }

                    // DeepSeek Editorial Overview & Roast
                    EditorialBand(background: theme.softBand, verticalPadding: 22) {
                        if let roast = verdict.roast, !roast.isEmpty {
                            Text("\"\(roast)\"")
                                .font(YuckTypography.dmSans(20, weight: .bold))
                                .foregroundStyle(theme.ink)
                            Spacer().frame(height: 12)
                        }

                        Text("FUNCTIONAL ANALYSIS")
                            .editorialEyebrow(EmeraldPalette.vibrant)
                        Spacer().frame(height: 6)
                        Text(verdict.overview)
                            .font(YuckTypography.prose)
                            .foregroundStyle(theme.ink)

                        if !verdict.keyTakeaways.isEmpty {
                            Spacer().frame(height: 14)
                            ForEach(verdict.keyTakeaways, id: \.self) { point in
                                HStack(alignment: .top, spacing: 8) {
                                    YuckIconView(icon: .botanicalLeaf, size: 14, color: EmeraldPalette.vibrant)
                                        .padding(.top, 3)
                                    Text(point)
                                        .font(YuckTypography.proseSmall)
                                        .foregroundStyle(theme.subtleInk)
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    }

                    // Negatives Hairline Ledger
                    if !verdict.negatives.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("CONCERNS & RED FLAGS")
                                .editorialEyebrow(theme.badInk)
                                .padding(.top, 24)

                            ForEach(verdict.negatives) { row in
                                Button {
                                    inspectedItem = InspectableIngredient(
                                        name: row.detailItems.first ?? appState.t(row.labelKey),
                                        subtitle: row.detailItems.joined(separator: ", "),
                                        riskLevel: row.level == .bad ? .high : .moderate,
                                        regulatoryNote: AdditiveDatabase.getMetadata(for: row.detailItems.first ?? row.id)?.concern
                                            ?? "Flagged under your active Shield & Yuck deterministic scoring thresholds."
                                    )
                                } label: {
                                    AccentRailRow(
                                        railColor: row.level == .bad ? theme.badInk : theme.warnInk,
                                        eyebrow: row.detailItems.isEmpty ? nil : row.detailItems.prefix(3).joined(separator: " · "),
                                        title: appState.t(row.labelKey),
                                        subtitle: nil
                                    ) {
                                        HStack(spacing: 8) {
                                            Text(row.valueText)
                                                .font(YuckTypography.tabularNumber)
                                                .foregroundStyle(row.level == .bad ? theme.badInk : theme.warnInk)
                                            YuckIconView(icon: .arrowRight, size: 13, color: theme.subtleInk)
                                        }
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 22)
                    }

                    // Positives Hairline Ledger
                    if !verdict.positives.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("CLEAN UPSIDES")
                                .editorialEyebrow(EmeraldPalette.vibrant)
                                .padding(.top, 22)

                            ForEach(verdict.positives) { row in
                                AccentRailRow(
                                    railColor: EmeraldPalette.vibrant,
                                    eyebrow: row.detailItems.isEmpty ? nil : row.detailItems.prefix(3).joined(separator: " · "),
                                    title: appState.t(row.labelKey),
                                    subtitle: nil
                                ) {
                                    Text(row.valueText)
                                        .font(YuckTypography.tabularNumber)
                                        .foregroundStyle(EmeraldPalette.vibrant)
                                }
                            }
                        }
                        .padding(.horizontal, 22)
                    }

                    // Body Impact Rules
                    if !verdict.bodyEffects.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("BODY & BARRIER IMPACT")
                                .editorialEyebrow(theme.subtleInk)
                                .padding(.top, 22)

                            ForEach(verdict.bodyEffects) { eff in
                                AccentRailRow(
                                    railColor: eff.level == .good ? EmeraldPalette.vibrant : (eff.level == .bad ? theme.badInk : theme.warnInk),
                                    eyebrow: nil,
                                    title: readableEffectTitle(eff.key),
                                    subtitle: nil,
                                    icon: YuckIcon(rawValue: eff.iconName) ?? .botanicalLeaf
                                ) { EmptyView() }
                            }
                        }
                        .padding(.horizontal, 22)
                    }

                    // Clean Swaps + 1-Tap Add to Better Scans Checklist
                    if !verdict.alternatives.isEmpty {
                        EditorialBand(background: theme.mistBand, verticalPadding: 22) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("BETTER-SCANS UPGRADES")
                                        .editorialEyebrow(EmeraldPalette.deepForest)
                                    Text("Recommended Clean Swaps")
                                        .font(YuckTypography.sectionHeadline)
                                        .foregroundStyle(theme.ink)
                                }
                                Spacer()
                                EditorialSpotArt(name: "art_swap_upgrade_arrow", size: 58)
                            }

                            Spacer().frame(height: 12)
                            ForEach(verdict.alternatives) { alt in
                                AccentRailRow(
                                    railColor: EmeraldPalette.vibrant,
                                    eyebrow: "\(alt.brand.uppercased()) · SCORE \(alt.score)",
                                    title: alt.name,
                                    subtitle: alt.reason
                                ) {
                                    Button {
                                        addAlternativeToChecklist(alt)
                                    } label: {
                                        Text("+ Checklist")
                                            .font(YuckTypography.nunito(13, weight: .extraBold))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(EmeraldPalette.deepForest)
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            if let addedToast {
                                Text(addedToast)
                                    .font(YuckTypography.proseStrong)
                                    .foregroundStyle(EmeraldPalette.vibrant)
                                    .padding(.top, 10)
                            }
                        }
                        .padding(.top, 20)
                    }
                }
                .padding(.bottom, 36)
            }
            .background(theme.canvas)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: {
                        YuckIconView(icon: .closeCross, size: 17, color: theme.ink)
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

    private func actionLink(icon: YuckIcon, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                YuckIconView(icon: icon, size: 15, color: theme.deep)
                Text(label)
                    .font(YuckTypography.proseSmall)
                    .foregroundStyle(theme.ink)
            }
            .padding(.vertical, 6)
        }
        .buttonStyle(.plain)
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
            swapReason: alt.reason ?? "Cleaner upgrade from Verdict",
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
        addedToast = "Added \(alt.name) to Better-Scans & Shopping List ✓"
    }

    private func readableEffectTitle(_ key: String) -> String {
        switch key {
        case "effect_sugar_spike": return "Rapid blood glucose spike risk"
        case "effect_steady_energy": return "Steady clean-burning energy profile"
        case "effect_sat_fat": return "Elevated saturated fat density"
        case "effect_salt": return "High sodium load per 100g"
        case "effect_protein": return "Supportive protein satiety signal"
        case "effect_emulsifier_gut": return "Emulsifier flagged for gut barrier stress"
        case "effect_seed_oil_inflam": return "Refined industrial seed-oil lipid load"
        case "effect_ultra_processed": return "NOVA 4 ultra-processed matrix"
        case "effect_skin_hormone": return "Potential endocrine-disrupting INCI"
        case "effect_skin_pores": return "Comedogenic pore-clogging risk"
        case "effect_skin_fragrance": return "Sensitizing undisclosed parfum"
        case "effect_skin_barrier": return "Supports calm lipid barrier repair"
        default: return key
        }
    }
}
