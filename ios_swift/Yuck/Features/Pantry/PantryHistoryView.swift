import SwiftUI
import SwiftData

enum PantryFilter: String, CaseIterable, Hashable {
    case all = "All"
    case food = "Food"
    case skincare = "Skincare"
    case poor = "Needs swap"
    case clean = "Clean 75+"
    case favorites = "Saved"
}

struct PantryHistoryView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \ScanRecord.scannedAt, order: .reverse) private var scans: [ScanRecord]
    @State private var filter: PantryFilter = .all
    @State private var searchQuery: String = ""
    @State private var showReports: Bool = false

    private var filteredScans: [ScanRecord] {
        scans.filter { rec in
            let matchesSearch = searchQuery.isEmpty
                || rec.productName.localizedCaseInsensitiveContains(searchQuery)
                || rec.brand.localizedCaseInsensitiveContains(searchQuery)
            guard matchesSearch else { return false }

            switch filter {
            case .all:       return true
            case .food:      return !rec.isCosmetic
            case .skincare:  return rec.isCosmetic
            case .poor:      return rec.score < 50
            case .clean:     return rec.score >= 75
            case .favorites: return rec.isFavorite
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Your Pantry")
                            .font(YuckTypography.screenTitle)
                            .foregroundStyle(theme.ink)
                        Text("\(scans.count) items checked")
                            .font(YuckTypography.proseSmall)
                            .foregroundStyle(theme.subtleInk)
                    }
                    Spacer()
                    Button {
                        showReports = true
                    } label: {
                        Text("Weekly report")
                            .font(YuckTypography.caption)
                            .foregroundStyle(EmeraldPalette.deepForest)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(EmeraldPalette.mintWhisper.opacity(0.45))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(TactilePressStyle())
                }

                // Rounded Search Bar
                HStack(spacing: 10) {
                    YuckIconView(icon: .searchLens, size: 16, color: theme.subtleInk)
                    TextField("Search your scans...", text: $searchQuery)
                        .font(YuckTypography.proseSmall)
                        .foregroundStyle(theme.ink)
                }
                .padding(.horizontal, 14)
                .frame(height: 44)
                .background(theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(theme.hairline, lineWidth: 1)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 10)

            // Edge-to-edge scrolling rounded filter chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(PantryFilter.allCases, id: \.self) { f in
                        let selected = filter == f
                        Button {
                            withAnimation(YuckMotion.snappy) {
                                filter = f
                            }
                        } label: {
                            Text(f.rawValue)
                                .font(YuckTypography.caption)
                                .foregroundStyle(selected ? .white : theme.ink)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 7)
                                .background(selected ? EmeraldPalette.deepForest : theme.card)
                                .clipShape(Capsule())
                                .overlay {
                                    Capsule().stroke(selected ? EmeraldPalette.deepForest : theme.hairline, lineWidth: 1)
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
                    FloatingSpotArt(name: "art_empty_pantry_jar", size: 110, breathing: true)
                    Text("No scans match right now")
                        .font(YuckTypography.subheadline)
                        .foregroundStyle(theme.ink)
                    YuckPrimaryButton(title: "Scan New Product", icon: .scanFrame) {
                        appState.openScanner(mode: .barcode)
                    }
                    .padding(.horizontal, 44)
                    Spacer()
                }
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
                                    size: 48
                                )

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(rec.productName)
                                        .font(YuckTypography.nunito(15, weight: .bold))
                                        .foregroundStyle(theme.ink)
                                        .lineLimit(2)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Text(rec.brand.isEmpty ? rec.categoryBucket : "\(rec.brand) · \(rec.categoryBucket)")
                                        .font(YuckTypography.caption)
                                        .foregroundStyle(theme.subtleInk)
                                        .lineLimit(2)
                                        .fixedSize(horizontal: false, vertical: true)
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
        .background(theme.canvas)
        .sheet(isPresented: $showReports) {
            PantryReportsView()
        }
    }
}
