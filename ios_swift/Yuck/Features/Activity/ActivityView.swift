import SwiftUI
import SwiftData

enum ActivitySegment: Hashable {
    case history
    case swaps
    case top
}

enum TopPicksCategory: String, CaseIterable, Hashable {
    case all = "All"
    case skincare = "Skincare"
    case snacks = "Snacks"
    case drinks = "Drinks"
    case chocolate = "Chocolate"
    case nutButters = "Nut Butters"
    case oils = "Oils"
}

enum ActivityHistoryFilter: String, CaseIterable, Hashable {
    case all = "All"
    case food = "Food"
    case beauty = "Beauty"
    case favorites = "Saved"
}

struct ActivityView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \ScanRecord.scannedAt, order: .reverse) private var scans: [ScanRecord]
    @Query(sort: \UpgradeChecklistItem.createdAt, order: .reverse) private var upgrades: [UpgradeChecklistItem]

    @State private var segment: ActivitySegment
    @State private var historyFilter: ActivityHistoryFilter = .all
    @State private var topCategory: TopPicksCategory = .all
    @State private var historyQuery: String = ""
    @State private var showReports: Bool = false

    // AI Web Swap Finder state
    @State private var swapSearchText: String = ""
    @State private var swapSearchCosmetic: Bool = false
    @State private var isSearchingSwaps: Bool = false
    @State private var aiSwapResults: [Alternative] = []

    init(initialSegment: ActivitySegment = .history) {
        _segment = State(initialValue: initialSegment)
    }

    private var filteredScans: [ScanRecord] {
        scans.filter { rec in
            let matchesSearch = historyQuery.isEmpty
                || rec.productName.localizedCaseInsensitiveContains(historyQuery)
                || rec.brand.localizedCaseInsensitiveContains(historyQuery)
            guard matchesSearch else { return false }

            switch historyFilter {
            case .all:       return true
            case .food:      return !rec.isCosmetic
            case .beauty:    return rec.isCosmetic
            case .favorites: return rec.isFavorite
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Activity")
                            .font(YuckTypography.screenTitle)
                            .foregroundStyle(theme.ink)
                        let swapCount = upgrades.filter { !$0.isCompleted }.count
                        Text("\(scans.count) checked · \(swapCount) clean \(swapCount == 1 ? "swap" : "swaps")")
                            .font(YuckTypography.proseSmall)
                            .foregroundStyle(theme.subtleInk)
                    }
                    Spacer()
                    Button {
                        showReports = true
                    } label: {
                        Text("Reports")
                            .font(YuckTypography.caption)
                            .foregroundStyle(theme.interactiveTint)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(theme.softBand)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(TactilePressStyle())
                }

                SlidingSegmentControl(
                    options: [
                        (.history, "History"),
                        (.swaps, "Swaps"),
                        (.top, "Top Picks"),
                    ],
                    selection: $segment
                )
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 10)

            switch segment {
            case .history:
                historyTabBody
            case .swaps:
                swapsTabBody
            case .top:
                topPicksBody
            }
        }
        .background(theme.canvas)
        .sheet(isPresented: $showReports) {
            PantryReportsView()
        }
    }

    // MARK: - History Tab

    private var historyTabBody: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                YuckIconView(icon: .searchLens, size: 16, color: theme.subtleInk)
                TextField("Search food & skincare scans...", text: $historyQuery)
                    .font(YuckTypography.proseSmall)
                    .foregroundStyle(theme.ink)
                if !historyQuery.isEmpty {
                    Button { historyQuery = "" } label: {
                        YuckIconView(icon: .closeCross, size: 12, color: theme.subtleInk)
                    }
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 44)
            .background(theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(theme.hairline, lineWidth: 1)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 8)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(ActivityHistoryFilter.allCases, id: \.self) { f in
                        let selected = historyFilter == f
                        Button {
                            withAnimation(YuckMotion.snappy) { historyFilter = f }
                        } label: {
                            Text(f.rawValue)
                                .font(YuckTypography.caption)
                                .foregroundStyle(selected ? .white : theme.ink)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(selected ? EmeraldPalette.vibrant : theme.card)
                                .clipShape(Capsule())
                                .overlay {
                                    Capsule().stroke(selected ? EmeraldPalette.vibrant : theme.hairline, lineWidth: 1)
                                }
                        }
                        .buttonStyle(TactilePressStyle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 4)
            }
            .padding(.bottom, 6)

            if filteredScans.isEmpty {
                VStack(spacing: 16) {
                    Spacer()
                    ZStack {
                        Circle()
                            .fill(theme.softBand)
                            .frame(width: 72, height: 72)
                        Image(systemName: "barcode.viewfinder")
                            .font(.system(size: 30, weight: .semibold))
                            .foregroundStyle(theme.interactiveTint)
                    }
                    Text(scans.isEmpty ? "No scans yet" : "No items match this filter")
                        .font(YuckTypography.subheadline)
                        .foregroundStyle(theme.ink)
                    YuckPrimaryButton(title: "Scan Food or Beauty", sfSymbol: "barcode.viewfinder") {
                        appState.openScanner(mode: .barcode)
                    }
                    .padding(.horizontal, 44)
                    Spacer()
                }
                .padding(.bottom, 96)
            } else {
                List {
                    ForEach(filteredScans) { rec in
                        Button {
                            appState.selectedVerdictRecord = rec
                        } label: {
                            HStack(spacing: 12) {
                                ProductThumbView(
                                    productName: rec.productName,
                                    categoryBucket: rec.categoryBucket,
                                    isCosmetic: rec.isCosmetic,
                                    imageURL: rec.decodedFacts?.imageURL,
                                    size: 50
                                )

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(rec.productName)
                                        .font(YuckTypography.nunito(15, weight: .bold))
                                        .foregroundStyle(theme.ink)
                                        .lineLimit(2)
                                        .fixedSize(horizontal: false, vertical: true)
                                    HStack(spacing: 6) {
                                        Text(rec.isCosmetic ? "Beauty" : "Food")
                                            .font(YuckTypography.nunito(10.5, weight: .bold))
                                            .foregroundStyle(theme.interactiveTint)
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 2)
                                            .background(theme.softBand)
                                            .clipShape(Capsule())
                                        Text(rec.brand.isEmpty ? rec.categoryBucket : rec.brand)
                                            .font(YuckTypography.caption)
                                            .foregroundStyle(theme.subtleInk)
                                            .lineLimit(1)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)

                                HStack(spacing: 6) {
                                    if rec.isFavorite {
                                        YuckIconView(icon: .heartSave, size: 13, color: EmeraldPalette.vibrant)
                                    }
                                    YuckScoreBadge(score: rec.score)
                                }
                            }
                            .padding(14)
                            .background(theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(theme.hairline.opacity(0.85), lineWidth: 1)
                            }
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(theme.canvas)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 5, leading: 20, bottom: 5, trailing: 20))
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                modelContext.delete(rec)
                                try? modelContext.save()
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                        .swipeActions(edge: .leading) {
                            Button {
                                rec.isFavorite.toggle()
                                try? modelContext.save()
                            } label: {
                                Label("Save", systemImage: "heart")
                            }
                            .tint(EmeraldPalette.vibrant)
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .safeAreaPadding(.bottom, 96)
            }
        }
    }

    // MARK: - Swaps Tab (Food + Beauty + AI Swap Finder)

    private var swapsTabBody: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                // AI Swap Finder Card (matches Android AIService.findWebSwaps)
                YuckCard(padding: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Find a Clean Swap")
                                .font(YuckTypography.subheadline)
                                .foregroundStyle(theme.ink)
                            Spacer()
                            HStack(spacing: 6) {
                                swapTypeChip(title: "Food", isCosm: false)
                                swapTypeChip(title: "Beauty", isCosm: true)
                            }
                        }

                        HStack(spacing: 10) {
                            YuckIconView(icon: .searchLens, size: 16, color: theme.subtleInk)
                            TextField(
                                swapSearchCosmetic ? "e.g. CeraVe, Cetaphil, lotion..." : "e.g. Doritos, CeraVe, Nutella...",
                                text: $swapSearchText
                            )
                            .font(YuckTypography.proseSmall)
                            .foregroundStyle(theme.ink)
                            .submitLabel(.search)
                            .onSubmit { runAISwapSearch() }

                            Button(action: runAISwapSearch) {
                                if isSearchingSwaps {
                                    ProgressView().tint(.white)
                                        .frame(width: 34, height: 34)
                                } else {
                                    YuckIconView(icon: .arrowRight, size: 15, color: .white)
                                        .frame(width: 34, height: 34)
                                }
                            }
                            .background(EmeraldPalette.vibrant)
                            .clipShape(Circle())
                            .disabled(isSearchingSwaps || swapSearchText.trimmingCharacters(in: .whitespacesAndNewlines).count < 2)
                        }
                        .padding(.horizontal, 12)
                        .frame(height: 46)
                        .background(theme.softBand)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                        if !aiSwapResults.isEmpty {
                            VStack(spacing: 8) {
                                ForEach(aiSwapResults) { alt in
                                    Button {
                                        appState.openSwapPreview(alternative: alt, isCosmetic: swapSearchCosmetic, modelContext: modelContext)
                                    } label: {
                                        HStack(spacing: 10) {
                                            ProductThumbView(
                                                productName: alt.name,
                                                categoryBucket: swapSearchCosmetic ? "Skincare" : "Food",
                                                isCosmetic: swapSearchCosmetic,
                                                imageURL: alt.imageURL,
                                                size: 42
                                            )
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(alt.name)
                                                    .font(YuckTypography.listTitle)
                                                    .foregroundStyle(theme.ink)
                                                    .lineLimit(1)
                                                Text(alt.reason ?? alt.brand)
                                                    .font(YuckTypography.caption)
                                                    .foregroundStyle(theme.subtleInk)
                                                    .lineLimit(2)
                                            }
                                            Spacer()
                                            YuckScoreBadge(score: alt.score)
                                        }
                                        .padding(10)
                                        .background(theme.softBand)
                                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    }
                                    .buttonStyle(TactilePressStyle())
                                }
                            }
                        }
                    }
                }

                // Your Pending Swaps from Low-Scoring Scans
                if !upgrades.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Your Scan Upgrades")
                            .font(YuckTypography.sectionHeadline)
                            .foregroundStyle(theme.ink)

                        ForEach(upgrades) { item in
                            let isCosm = ["Skincare", "Haircare", "Body"].contains(item.categoryBucket)
                            YuckCard(padding: 14) {
                                HStack(spacing: 10) {
                                    ProductThumbView(
                                        productName: item.cleanSwapName,
                                        categoryBucket: item.categoryBucket,
                                        isCosmetic: isCosm,
                                        size: 42
                                    )
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.cleanSwapName)
                                            .font(YuckTypography.nunito(14.5, weight: .bold))
                                            .foregroundStyle(theme.ink)
                                            .lineLimit(2)
                                            .minimumScaleFactor(0.88)
                                            .fixedSize(horizontal: false, vertical: true)
                                        Text("Instead of \(item.poorProductName) (\(item.poorScore))")
                                            .font(YuckTypography.nunito(12, weight: .medium))
                                            .foregroundStyle(theme.subtleInk)
                                            .lineLimit(2)
                                            .minimumScaleFactor(0.88)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)

                                    HStack(spacing: 6) {
                                        YuckScoreBadge(score: item.cleanSwapScore)
                                        Button {
                                            withAnimation(YuckMotion.bouncy) {
                                                item.isCompleted.toggle()
                                                item.completedAt = item.isCompleted ? Date() : nil
                                                try? modelContext.save()
                                            }
                                        } label: {
                                            BotanicalCheckCircle(checked: item.isCompleted)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                }

                // Curated Clean Skincare & Food Swaps (Interleaved so both Beauty & Food shine!)
                VStack(alignment: .leading, spacing: 10) {
                    Text("Top Beauty & Food Clean Picks")
                        .font(YuckTypography.sectionHeadline)
                        .foregroundStyle(theme.ink)

                    ForEach(interleavedCleanPicks()) { swap in
                        let isCosm = swap.categoryKey == "skincare"
                        Button {
                            appState.openSwapPreview(alternative: swap.toAlternative(), isCosmetic: isCosm, modelContext: modelContext)
                        } label: {
                            YuckCard(padding: 14) {
                                HStack(spacing: 10) {
                                    ProductThumbView(
                                        productName: swap.name,
                                        categoryBucket: isCosm ? "Skincare" : "",
                                        isCosmetic: isCosm,
                                        size: 44
                                    )
                                    VStack(alignment: .leading, spacing: 3) {
                                        HStack(spacing: 6) {
                                            Text(isCosm ? "Beauty" : "Food")
                                                .font(YuckTypography.nunito(10, weight: .bold))
                                                .foregroundStyle(theme.interactiveTint)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(theme.softBand)
                                                .clipShape(Capsule())
                                            Text(swap.brand)
                                                .font(YuckTypography.caption)
                                                .foregroundStyle(theme.subtleInk)
                                                .lineLimit(1)
                                        }
                                        Text(swap.name)
                                            .font(YuckTypography.nunito(14.5, weight: .bold))
                                            .foregroundStyle(theme.ink)
                                            .lineLimit(2)
                                            .minimumScaleFactor(0.88)
                                            .fixedSize(horizontal: false, vertical: true)
                                        Text(swap.reason)
                                            .font(YuckTypography.proseSmall)
                                            .foregroundStyle(theme.subtleInk)
                                            .lineLimit(2)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    YuckScoreBadge(score: swap.score)
                                }
                            }
                        }
                        .buttonStyle(TactilePressStyle())
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 124)
        }
    }

    // MARK: - Top Picks Tab (Yuka-style Top Rated Foods & Skincare)

    private var filteredTopPicks: [VerifiedSwapItem] {
        let base = VerifiedSwapsDatabase.allSwaps.filter { swap in
            switch topCategory {
            case .all:        return true
            case .skincare:   return swap.categoryKey == "skincare"
            case .snacks:     return ["chips", "cookies", "breakfast"].contains(swap.categoryKey)
            case .drinks:     return swap.categoryKey == "soda"
            case .chocolate:  return swap.categoryKey == "chocolate"
            case .nutButters: return swap.categoryKey == "nut_butter"
            case .oils:       return swap.categoryKey == "oil"
            }
        }
        return base.sorted { $0.score > $1.score }
    }

    private var topPicksBody: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(TopPicksCategory.allCases, id: \.self) { cat in
                        let selected = topCategory == cat
                        Button {
                            withAnimation(YuckMotion.snappy) { topCategory = cat }
                        } label: {
                            Text(cat.rawValue)
                                .font(YuckTypography.caption)
                                .foregroundStyle(selected ? .white : theme.ink)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(selected ? EmeraldPalette.vibrant : theme.card)
                                .clipShape(Capsule())
                                .overlay {
                                    Capsule().stroke(selected ? EmeraldPalette.vibrant : theme.hairline, lineWidth: 1)
                                }
                        }
                        .buttonStyle(TactilePressStyle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 6)
            }
            .padding(.bottom, 6)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    let visiblePicks = appState.isPro ? filteredTopPicks : Array(filteredTopPicks.prefix(2))
                    ForEach(visiblePicks) { swap in
                        let isCosm = swap.categoryKey == "skincare"
                        Button {
                            appState.openSwapPreview(
                                alternative: swap.toAlternative(),
                                isCosmetic: isCosm,
                                modelContext: modelContext
                            )
                        } label: {
                            YuckCard(padding: 14) {
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack(spacing: 10) {
                                        ProductThumbView(
                                            productName: swap.name,
                                            categoryBucket: isCosm ? "Skincare" : "",
                                            isCosmetic: isCosm,
                                            size: 44
                                        )
                                        VStack(alignment: .leading, spacing: 3) {
                                            HStack(spacing: 6) {
                                                Text(isCosm ? "Beauty" : "Food")
                                                    .font(YuckTypography.nunito(10, weight: .bold))
                                                    .foregroundStyle(theme.interactiveTint)
                                                    .padding(.horizontal, 6)
                                                    .padding(.vertical, 2)
                                                    .background(theme.softBand)
                                                    .clipShape(Capsule())
                                                Text(swap.brand)
                                                    .font(YuckTypography.caption)
                                                    .foregroundStyle(theme.subtleInk)
                                                    .lineLimit(1)
                                            }
                                            Text(swap.name)
                                                .font(YuckTypography.nunito(14.5, weight: .bold))
                                                .foregroundStyle(theme.ink)
                                                .lineLimit(2)
                                                .minimumScaleFactor(0.88)
                                                .fixedSize(horizontal: false, vertical: true)
                                            Text(swap.reason)
                                                .font(YuckTypography.proseSmall)
                                                .foregroundStyle(theme.subtleInk)
                                                .lineLimit(2)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        YuckScoreBadge(score: swap.score)
                                    }

                                    if !swap.cleanHighlights.isEmpty {
                                        HStack(spacing: 6) {
                                            ForEach(Array(swap.cleanHighlights.prefix(2)), id: \.self) { tag in
                                                Text(tag)
                                                    .font(YuckTypography.nunito(11, weight: .semiBold))
                                                    .foregroundStyle(theme.interactiveTint)
                                                    .padding(.horizontal, 8)
                                                    .padding(.vertical, 4)
                                                    .background(theme.softBand)
                                                    .clipShape(Capsule())
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        .buttonStyle(TactilePressStyle())
                    }

                    if !appState.isPro && filteredTopPicks.count > 2 {
                        YuckCard(padding: 18) {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Unlock all \(filteredTopPicks.count) Top Picks")
                                    .font(YuckTypography.sectionHeadline)
                                    .foregroundStyle(theme.ink)
                                Text("Browse clean snacks, oils, drinks, chocolates, and gentle skincare vetted for high scores.")
                                    .font(YuckTypography.proseSmall)
                                    .foregroundStyle(theme.subtleInk)
                                YuckPrimaryButton(title: "Try 3 Days Free", sfSymbol: "arrow.right") {
                                    appState.presentPaywall()
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 124)
            }
        }
    }

    private func interleavedCleanPicks() -> [VerifiedSwapItem] {
        let beauty = VerifiedSwapsDatabase.allSwaps.filter { $0.categoryKey == "skincare" }
        let food = VerifiedSwapsDatabase.allSwaps.filter { $0.categoryKey != "skincare" && $0.score >= 90 }
        var combined: [VerifiedSwapItem] = []
        for idx in 0..<max(beauty.count, food.count) {
            if idx < beauty.count { combined.append(beauty[idx]) }
            if idx < food.count { combined.append(food[idx]) }
        }
        return Array(combined.prefix(6))
    }

    private func swapTypeChip(title: String, isCosm: Bool) -> some View {
        let selected = swapSearchCosmetic == isCosm
        return Button {
            withAnimation(YuckMotion.snappy) { swapSearchCosmetic = isCosm }
        } label: {
            Text(title)
                .font(YuckTypography.caption)
                .foregroundStyle(selected ? .white : theme.ink)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(selected ? EmeraldPalette.vibrant : theme.softBand)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func runAISwapSearch() {
        guard appState.isPro else {
            appState.presentPaywall()
            return
        }
        let q = swapSearchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard q.count >= 2, !isSearchingSwaps else { return }
        isSearchingSwaps = true
        Task {
            let results = await DeepSeekAnalyzerService.findCleanSwaps(
                for: q,
                isCosmetic: swapSearchCosmetic,
                profile: appState.profile
            )
            // Enrich swaps with real product images concurrently
            var withImages = results
            for i in withImages.indices {
                withImages[i].imageURL = await ProductLookupService.fetchProductImageURL(
                    for: "\(withImages[i].brand) \(withImages[i].name)",
                    isCosmetic: swapSearchCosmetic
                )
            }
            await MainActor.run {
                aiSwapResults = withImages
                isSearchingSwaps = false
            }
        }
    }
}
