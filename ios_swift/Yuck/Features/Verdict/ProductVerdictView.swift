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
    var initialExpandedRowID: String? = nil

    @State private var inspectedItem: InspectableIngredient? = nil
    @State private var isSharePresented: Bool = false
    @State private var addedToast: String? = nil
    @State private var showPerServing: Bool = false
    @State private var breakdownExpanded: Bool = false
    @State private var didSyncDefaultServing: Bool = false
    @State private var expandedRowIDs: Set<String> = []
    @State private var showMethodology: Bool = false

    var body: some View {
        let facts = record.decodedFacts ?? ProductFacts(
            barcode: record.barcode,
            name: record.productName,
            brand: record.brand,
            category: record.isCosmetic ? .cosmetic : .food
        )
        let verdict = record.decodedVerdict ?? ScoringEngine.scoreProduct(facts, profile: appState.profile)
        let servingFactor: Double = {
            guard showPerServing, let sg = facts.servingSizeG, sg > 0 else { return 1.0 }
            return sg / 100.0
        }()
        let unitLabel: String = {
            if showPerServing, let sg = facts.servingSizeG, sg > 0 {
                return "per serving (\(Int(sg.rounded()))g)"
            }
            return "per 100 g"
        }()

        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 13) {
                    // Non-blocking AI Enrichment Status Pill
                    if appState.isEnrichingVerdict {
                        HStack(spacing: 8) {
                            ProgressView()
                                .scaleEffect(0.8)
                                .tint(theme.interactiveTint)
                            Text("Refining ingredients & cleaner swaps...")
                                .font(YuckTypography.caption)
                                .foregroundStyle(theme.interactiveTint)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(theme.softBand)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    // Estimate Warning Banner (Anti-Misinfo Transparency)
                    if verdict.hasEstimates {
                        YuckCard(
                            background: theme.warnBand,
                            cornerRadius: 16,
                            padding: 14,
                            borderColor: theme.warnInk.opacity(0.35)
                        ) {
                            HStack(spacing: 12) {
                                Image(systemName: "doc.text.viewfinder")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(theme.warnInk)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Estimated score (missing full label)")
                                        .font(YuckTypography.caption)
                                        .foregroundStyle(theme.warnInk)
                                    Text("Scan the back label to verify every ingredient.")
                                        .font(YuckTypography.proseSmall)
                                        .foregroundStyle(theme.ink)
                                }
                                Spacer()
                                Button {
                                    appState.pendingLabelPrompt = PendingLabelPrompt(
                                        barcode: record.barcode,
                                        facts: facts,
                                        verdict: verdict
                                    )
                                    dismiss()
                                } label: {
                                    Text("Scan Label")
                                        .font(YuckTypography.caption)
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(EmeraldPalette.vibrant)
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(TactilePressStyle())
                            }
                        }
                    }

                    // Personal Blacklist Alert Banner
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

                    // Visual Product Hero Card (Packshot + Title + Crisp Yuka Status Dot + Quick Actions)
                    YuckCard(padding: 15) {
                        VStack(alignment: .leading, spacing: 13) {
                            HStack(alignment: .top, spacing: 14) {
                                ProductThumbView(
                                    productName: record.productName,
                                    categoryBucket: record.categoryBucket,
                                    isCosmetic: record.isCosmetic,
                                    imageURL: facts.imageURL,
                                    size: 74
                                )

                                VStack(alignment: .leading, spacing: 6) {
                                    Text(record.productName)
                                        .font(YuckTypography.nunito(19, weight: .bold))
                                        .foregroundStyle(theme.ink)
                                        .lineLimit(3)
                                        .minimumScaleFactor(0.86)
                                        .fixedSize(horizontal: false, vertical: true)

                                    Text(record.brand.isEmpty ? record.categoryBucket : "\(record.brand) · \(record.isCosmetic ? "Beauty" : record.categoryBucket)")
                                        .font(YuckTypography.proseSmall)
                                        .foregroundStyle(theme.subtleInk)

                                    HStack(spacing: 6) {
                                        YuckScoreBadge(score: verdict.score, showLabel: true)
                                        Button {
                                            showMethodology = true
                                        } label: {
                                            Image(systemName: "info.circle")
                                                .font(.system(size: 16, weight: .semibold))
                                                .foregroundStyle(theme.subtleInk)
                                                .frame(width: 44, height: 44)
                                                .contentShape(Rectangle())
                                        }
                                        .buttonStyle(.plain)
                                        .accessibilityLabel("How Yuck scores products")
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }

                            if appState.profile.showFunnyRoast, let roast = verdict.roast, !roast.isEmpty {
                                Text(roast)
                                    .font(YuckTypography.proseStrong)
                                    .foregroundStyle(theme.ink)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 10)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(theme.softBand)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }

                            HStack(spacing: 6) {
                                actionPill(
                                    sfSymbol: record.isFavorite ? "heart.fill" : "heart",
                                    label: record.isFavorite ? "Saved" : "Save",
                                    active: record.isFavorite
                                ) {
                                    record.isFavorite.toggle()
                                    try? modelContext.save()
                                }
                                actionPill(sfSymbol: "sparkles", label: "Ask AI") {
                                    appState.askAIAboutProduct(record)
                                }
                                actionPill(sfSymbol: "arrow.left.arrow.right", label: "Compare") {
                                    appState.comparePrefillRecord = record
                                    appState.pendingPostDismissAction = .showCompare
                                    dismiss()
                                }
                                actionPill(sfSymbol: "square.and.arrow.up", label: "Share") {
                                    isSharePresented = true
                                }
                            }
                        }
                    }
                    .staggeredEntrance(0)

                    // Per 100g / Per Serving Toggle (Food only when serving info available)
                    if !verdict.isCosmetic && (facts.servingSizeG ?? 0) > 0 {
                        SlidingSegmentControl(
                            options: [
                                (false, "Per 100 g"),
                                (true, "Per Serving (\(Int((facts.servingSizeG ?? 30).rounded()))g)")
                            ],
                            selection: $showPerServing
                        )
                    }

                    // Negatives (Expandable Yuka-style rows with inline scale bars & scientific info)
                    if !verdict.negatives.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Negatives")
                                    .font(YuckTypography.sectionHeadline)
                                    .foregroundStyle(theme.ink)
                                Spacer()
                                if !verdict.isCosmetic {
                                    Text(unitLabel)
                                        .font(YuckTypography.caption)
                                        .foregroundStyle(theme.subtleInk)
                                }
                            }
                            .padding(.horizontal, 4)

                            YuckCard(padding: 16) {
                                VStack(spacing: 0) {
                                    ForEach(Array(verdict.negatives.enumerated()), id: \.element.id) { idx, row in
                                        expandableFactRow(
                                            row: row,
                                            isPositive: false,
                                            factor: servingFactor,
                                            showDivider: idx < verdict.negatives.count - 1
                                        )
                                    }
                                }
                            }
                        }
                        .staggeredEntrance(1)
                    }

                    // Positives (Expandable Yuka-style rows with inline scale bars)
                    if !verdict.positives.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Positives")
                                    .font(YuckTypography.sectionHeadline)
                                    .foregroundStyle(theme.ink)
                                Spacer()
                                if !verdict.isCosmetic {
                                    Text(unitLabel)
                                        .font(YuckTypography.caption)
                                        .foregroundStyle(theme.subtleInk)
                                }
                            }
                            .padding(.horizontal, 4)

                            YuckCard(padding: 16) {
                                VStack(spacing: 0) {
                                    ForEach(Array(verdict.positives.enumerated()), id: \.element.id) { idx, row in
                                        expandableFactRow(
                                            row: row,
                                            isPositive: true,
                                            factor: servingFactor,
                                            showDivider: idx < verdict.positives.count - 1
                                        )
                                    }
                                }
                            }
                        }
                        .staggeredEntrance(2)
                    }

                    // Quick Glance 2x2 Metric Tiles
                    let quickTiles = buildQuickTiles(facts: facts, verdict: verdict, factor: servingFactor, unitLabel: unitLabel)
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
                        .staggeredEntrance(3)
                    }

                    // Score Breakdown Card (60 Nutrition / 30 Additives / 10 Processing + Fairness Cap)
                    if let bd = verdict.breakdown {
                        scoreBreakdownSection(bd, score: verdict.score)
                    }

                    // Energy Split Bar (Caloric macro split for Food)
                    if !verdict.isCosmetic, let nut = facts.nutrition, hasMacroData(nut) {
                        energySplitSection(nut, factor: servingFactor)
                    }

                    // In Short Overview Card
                    if !verdict.overview.isEmpty {
                        YuckCard(padding: 16) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("In short")
                                    .font(YuckTypography.caption)
                                    .foregroundStyle(EmeraldPalette.vibrant)
                                Text(verdict.overview)
                                    .font(YuckTypography.proseSmall)
                                    .foregroundStyle(theme.ink)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }

                    // Cleaner Swaps (Tappable to preview full alternative!)
                    if !verdict.alternatives.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Cleaner swaps")
                                    .font(YuckTypography.sectionHeadline)
                                    .foregroundStyle(theme.ink)
                                if !appState.isPro {
                                    Text("PRO")
                                        .font(YuckTypography.nunito(10, weight: .bold))
                                        .foregroundStyle(EmeraldPalette.vibrant)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 3)
                                        .background(theme.softBand)
                                        .clipShape(Capsule())
                                }
                                Spacer()
                                Image(systemName: "arrow.up.right.circle.fill")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(EmeraldPalette.vibrant)
                            }
                            .padding(.horizontal, 4)

                            YuckCard(padding: 14) {
                                VStack(spacing: 0) {
                                    ForEach(Array(verdict.alternatives.enumerated()), id: \.element.id) { idx, alt in
                                        HStack(spacing: 12) {
                                            Button {
                                                appState.openSwapPreview(
                                                    alternative: alt,
                                                    isCosmetic: record.isCosmetic,
                                                    modelContext: modelContext
                                                )
                                            } label: {
                                                HStack(spacing: 12) {
                                                    ProductThumbView(
                                                        productName: alt.name,
                                                        categoryBucket: record.categoryBucket,
                                                        isCosmetic: record.isCosmetic,
                                                        imageURL: alt.imageURL,
                                                        size: 44
                                                    )
                                                    VStack(alignment: .leading, spacing: 2) {
                                                        Text(alt.name)
                                                            .font(YuckTypography.listTitle)
                                                            .foregroundStyle(theme.ink)
                                                            .lineLimit(2)
                                                            .multilineTextAlignment(.leading)
                                                        Text("\(alt.brand) · \(alt.score)/100")
                                                            .font(YuckTypography.caption)
                                                            .foregroundStyle(EmeraldPalette.vibrant)
                                                    }
                                                }
                                            }
                                            .buttonStyle(.plain)

                                            Spacer(minLength: 4)

                                            Button {
                                                guard appState.isPro else {
                                                    appState.presentPaywall()
                                                    return
                                                }
                                                withAnimation(YuckMotion.bouncy) {
                                                    addAlternativeToChecklist(alt)
                                                }
                                            } label: {
                                                Text(appState.isPro ? "+ Save" : "Unlock")
                                                    .font(YuckTypography.caption)
                                                    .foregroundStyle(.white)
                                                    .padding(.horizontal, 12)
                                                    .padding(.vertical, 7)
                                                    .background(EmeraldPalette.vibrant)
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
                                            .foregroundStyle(EmeraldPalette.vibrant)
                                            .padding(.top, 10)
                                    }
                                }
                            }
                        }
                        .staggeredEntrance(4)
                    }

                    // Wrong Category? 1-Tap Food <-> Cosmetic Switcher (matches Android ProductSheet 12.5)
                    Button {
                        withAnimation(YuckMotion.snappy) {
                            appState.toggleProductCategory(for: record, modelContext: modelContext)
                        }
                    } label: {
                        Text(record.isCosmetic ? "Wrong type? Switch to Food & Drink" : "Wrong type? Switch to Cosmetic & Beauty")
                            .font(YuckTypography.proseSmall)
                            .foregroundStyle(theme.subtleInk)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .background(theme.canvas)
            .onAppear {
                if !didSyncDefaultServing {
                    didSyncDefaultServing = true
                    showPerServing = appState.profile.usePerServing && (facts.servingSizeG ?? 0) > 0
                }
                if let initialExpandedRowID {
                    expandedRowIDs.insert(initialExpandedRowID)
                }
            }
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
            .sheet(isPresented: $showMethodology) {
                MethodologySheetView()
            }
        }
    }

    // MARK: - Expandable Nutrition & Additive Fact Rows

    @ViewBuilder
    private func expandableFactRow(
        row: FactRowData,
        isPositive: Bool,
        factor: Double,
        showDivider: Bool
    ) -> some View {
        let isExpanded = expandedRowIDs.contains(row.id)
        let dotColor: Color = isPositive ? EmeraldPalette.vibrant : (row.level == .bad ? theme.badInk : theme.warnInk)
        let title = isPositive ? positiveDisplayTitle(for: row) : appState.t(row.labelKey)
        let displayVal = formattedFactValue(row: row, factor: factor)
        let isBeneficialScale = (row.id == "fiber" || row.id == "protein")

        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(YuckMotion.snappy) {
                    if isExpanded {
                        expandedRowIDs.remove(row.id)
                    } else {
                        expandedRowIDs.insert(row.id)
                    }
                }
            } label: {
                YuckListRow(
                    leadingDotColor: dotColor,
                    title: title,
                    subtitle: row.detailItems.isEmpty ? nil : row.detailItems.prefix(3).joined(separator: ", "),
                    showDivider: false
                ) {
                    HStack(spacing: 6) {
                        Text(displayVal)
                            .font(YuckTypography.proseStrong)
                            .foregroundStyle(dotColor)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(theme.subtleInk)
                            .rotationEffect(.degrees(isExpanded ? 180 : 0))
                    }
                }
            }
            .buttonStyle(.plain)

            if isExpanded {
                VStack(alignment: .leading, spacing: 10) {
                    if let pos = row.scalePosition {
                        NutritionScaleBar(
                            position: pos,
                            lowLabel: "Low",
                            highLabel: isBeneficialScale ? "Rich" : "Excess",
                            reversedColors: isBeneficialScale
                        )
                    }

                    if !row.detailItems.isEmpty {
                        Text(row.detailItems.joined(separator: " · "))
                            .font(YuckTypography.proseSmall)
                            .foregroundStyle(theme.subtleInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if !isPositive || !row.detailItems.isEmpty {
                        Button {
                            inspectedItem = InspectableIngredient(
                                name: row.detailItems.first ?? title,
                                subtitle: row.detailItems.isEmpty ? title : row.detailItems.joined(separator: ", "),
                                riskLevel: isPositive ? .none : (row.level == .bad ? .high : .moderate),
                                regulatoryNote: CosmeticDatabase.evaluateIngredient(row.detailItems.first ?? row.id).explanation
                                    ?? AdditiveDatabase.getMetadata(for: row.detailItems.first ?? row.id)?.concern
                                    ?? (isPositive
                                        ? "Meets clean nutritional or formulation thresholds."
                                        : "Flagged based on ingredient safety thresholds & your active avoid rules.")
                            )
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "info.circle")
                                    .font(.system(size: 12, weight: .semibold))
                                Text("Scientific info")
                                    .font(YuckTypography.caption)
                            }
                            .foregroundStyle(theme.interactiveTint)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.leading, 22)
                .padding(.trailing, 4)
                .padding(.bottom, 12)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            if showDivider {
                YuckDivider(leadingInset: 22)
            }
        }
    }

    // MARK: - Subviews: Score Breakdown & Energy Split

    private func scoreBreakdownSection(_ bd: ScoreBreakdown, score: Int) -> some View {
        YuckCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                Button {
                    withAnimation(YuckMotion.snappy) { breakdownExpanded.toggle() }
                } label: {
                    HStack {
                        Text("Score Breakdown")
                            .font(YuckTypography.subheadline)
                            .foregroundStyle(theme.ink)
                        Spacer()
                        Text("\(score)/100")
                            .font(YuckTypography.caption)
                            .foregroundStyle(EmeraldPalette.vibrant)
                        YuckIconView(
                            icon: .chevronDown,
                            size: 13,
                            color: theme.subtleInk
                        )
                        .rotationEffect(.degrees(breakdownExpanded ? 180 : 0))
                    }
                }
                .buttonStyle(.plain)

                if breakdownExpanded {
                    breakdownBar(title: "Nutrition Quality", value: bd.nutrition, max: 60, color: EmeraldPalette.vibrant)
                    breakdownBar(title: "Additives & Safety", value: bd.additives, max: 30, color: EmeraldPalette.scorePoor)
                    breakdownBar(title: "Processing Level", value: bd.processing, max: 10, color: theme.interactiveTint)

                    if let capped = bd.cappedAt {
                        HStack(spacing: 8) {
                            YuckIconView(icon: .shieldCheck, size: 14, color: theme.badInk)
                            Text("Fairness cap applied: capped at \(capped)/100 due to high-risk ingredients or sugar.")
                                .font(YuckTypography.caption)
                                .foregroundStyle(theme.badInk)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(theme.badBand)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
            }
        }
    }

    private func breakdownBar(title: String, value: Double, max: Double, color: Color) -> some View {
        let fraction = Swift.max(0, Swift.min(1, value / max))
        return VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(title)
                    .font(YuckTypography.caption)
                    .foregroundStyle(theme.ink)
                Spacer()
                Text("\(Int(value.rounded())) / \(Int(max)) pts")
                    .font(YuckTypography.caption)
                    .foregroundStyle(color)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(theme.softBand).frame(height: 7)
                    Capsule().fill(color).frame(width: Swift.max(8, geo.size.width * fraction), height: 7)
                }
            }
            .frame(height: 7)
        }
    }

    private func hasMacroData(_ nut: NutritionPer100) -> Bool {
        let c = nut.carbsG ?? 0
        let f = nut.fatG ?? 0
        let p = nut.proteinG ?? 0
        return (c * 4 + f * 9 + p * 4) > 5
    }

    private func energySplitSection(_ nut: NutritionPer100, factor: Double) -> some View {
        let cCal = (nut.carbsG ?? 0) * 4
        let fCal = (nut.fatG ?? 0) * 9
        let pCal = (nut.proteinG ?? 0) * 4
        let total = Swift.max(1.0, cCal + fCal + pCal)
        let cPct = Int((cCal / total * 100).rounded())
        let fPct = Int((fCal / total * 100).rounded())
        let pPct = Swift.max(0, 100 - cPct - fPct)

        return YuckCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Energy Split")
                        .font(YuckTypography.subheadline)
                        .foregroundStyle(theme.ink)
                    Spacer()
                    if let kcal = nut.kcal {
                        Text("\(Int((kcal * factor).rounded())) kcal")
                            .font(YuckTypography.caption)
                            .foregroundStyle(theme.subtleInk)
                    }
                }

                GeometryReader { geo in
                    HStack(spacing: 2) {
                        if cPct > 0 {
                            Rectangle()
                                .fill(Color(hex: 0xF39C12))
                                .frame(width: geo.size.width * CGFloat(cPct) / 100)
                        }
                        if fPct > 0 {
                            Rectangle()
                                .fill(Color(hex: 0xE74C3C))
                                .frame(width: geo.size.width * CGFloat(fPct) / 100)
                        }
                        if pPct > 0 {
                            Rectangle()
                                .fill(EmeraldPalette.vibrant)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .clipShape(Capsule())
                }
                .frame(height: 10)

                HStack {
                    macroLegend(label: "Carbs", pct: cPct, grams: (nut.carbsG ?? 0) * factor, color: Color(hex: 0xF39C12))
                    Spacer()
                    macroLegend(label: "Fat", pct: fPct, grams: (nut.fatG ?? 0) * factor, color: Color(hex: 0xE74C3C))
                    Spacer()
                    macroLegend(label: "Protein", pct: pPct, grams: (nut.proteinG ?? 0) * factor, color: EmeraldPalette.vibrant)
                }
            }
        }
    }

    private func macroLegend(label: String, pct: Int, grams: Double, color: Color) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 8, height: 8)
            VStack(alignment: .leading, spacing: 1) {
                Text("\(label) \(pct)%")
                    .font(YuckTypography.caption)
                    .foregroundStyle(theme.ink)
                Text(String(format: "%.1f g", grams))
                    .font(YuckTypography.nunito(11, weight: .medium))
                    .foregroundStyle(theme.subtleInk)
            }
        }
    }

    // MARK: - Helpers

    private func positiveDisplayTitle(for row: FactRowData) -> String {
        switch row.id {
        case "pores":     return "Non-comedogenic"
        case "fragrance": return "Fragrance-free"
        case "hormones":  return "No endocrine disruptors"
        case "irritants": return "Gentle on skin"
        default:          return appState.t(row.labelKey)
        }
    }

    private func formattedFactValue(row: FactRowData, factor: Double) -> String {
        if row.id == "personal_blacklist" { return "Flagged" }
        guard factor != 1.0, let val = row.value else { return row.valueText }
        let scaled = val * factor
        if row.id == "calories" { return "\(Int(scaled.rounded())) kcal" }
        return String(format: "%.1f g", scaled)
    }

    private struct QuickMetricTile: Identifiable {
        let id: String
        let icon: YuckIcon
        let value: String
        let label: String
        let color: Color
    }

    private func buildQuickTiles(facts: ProductFacts, verdict: ProductVerdict, factor: Double, unitLabel: String) -> [QuickMetricTile] {
        var tiles: [QuickMetricTile] = []
        if facts.category == .cosmetic {
            let helpers = facts.cosmeticIngredients.filter { $0.concerns.contains(.helper) }.count
            let irritants = facts.cosmeticIngredients.filter { $0.risk >= .moderate }.count
            let hasFragrance = facts.cosmeticIngredients.contains { $0.concerns.contains(.fragrance) }
            let poreCloggers = facts.cosmeticIngredients.filter { $0.concerns.contains(.pores) }.count

            tiles.append(QuickMetricTile(id: "skin_soothe", icon: .cosmeticDrop, value: helpers > 0 ? "\(helpers) calming" : "Basic", label: "Barrier helpers", color: helpers > 0 ? EmeraldPalette.vibrant : theme.subtleInk))
            tiles.append(QuickMetricTile(id: "fragrance", icon: .fragranceMist, value: hasFragrance ? "Perfumed" : "None", label: "Fragrance", color: hasFragrance ? theme.warnInk : EmeraldPalette.vibrant))
            tiles.append(QuickMetricTile(id: "pores", icon: .poreDot, value: poreCloggers == 0 ? "Pore-safe" : "\(poreCloggers) risky", label: "Pore safety", color: poreCloggers == 0 ? EmeraldPalette.vibrant : theme.warnInk))
            tiles.append(QuickMetricTile(id: "irritants", icon: .shieldCheck, value: irritants == 0 ? "Clean" : "\(irritants) flagged", label: "Harsh actives", color: irritants == 0 ? EmeraldPalette.vibrant : theme.badInk))
        } else {
            if let sugar = facts.nutrition?.sugarG {
                let s = sugar * factor
                tiles.append(QuickMetricTile(id: "sugar", icon: .sugarCube, value: String(format: "%.1f g", s), label: "Sugar", color: sugar > 12 ? theme.badInk : (sugar > 5 ? theme.warnInk : EmeraldPalette.vibrant)))
            }
            if let kcal = facts.nutrition?.kcal {
                let k = kcal * factor
                tiles.append(QuickMetricTile(id: "kcal", icon: .flameEnergy, value: "\(Int(k.rounded())) kcal", label: "Energy", color: kcal > 400 ? theme.warnInk : EmeraldPalette.vibrant))
            }
            tiles.append(QuickMetricTile(
                id: "additives",
                icon: .flaskToxin,
                value: facts.additives.isEmpty ? "Zero" : "\(facts.additives.count) found",
                label: "Additives",
                color: facts.additives.isEmpty ? EmeraldPalette.vibrant : theme.badInk
            ))
            if let fib = facts.nutrition?.fiberG, fib >= 2 {
                tiles.append(QuickMetricTile(id: "fiber", icon: .fiberWheat, value: String(format: "%.1f g", fib * factor), label: "Fiber", color: EmeraldPalette.vibrant))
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

    private func actionPill(sfSymbol: String, label: String, active: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: sfSymbol)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(active ? .white : theme.interactiveTint)
                Text(label)
                    .font(YuckTypography.nunito(11.5, weight: .bold))
                    .foregroundStyle(active ? .white : theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, minHeight: 44)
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
        addedToast = "Added \(alt.name) to Clean Swaps ✓"
    }
}
