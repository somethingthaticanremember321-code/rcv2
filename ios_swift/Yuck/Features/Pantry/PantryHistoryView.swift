import SwiftUI
import SwiftData

enum PantryFilter: String, CaseIterable, Hashable {
    case all = "All"
    case food = "Food"
    case skincare = "Skincare"
    case poor = "Needs Upgrade"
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
            case .all: return true
            case .food: return !rec.isCosmetic
            case .skincare: return rec.isCosmetic
            case .poor: return rec.score < 50
            case .clean: return rec.score >= 75
            case .favorites: return rec.isFavorite
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            EditorialBand(background: theme.softBand, verticalPadding: 18) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("PANTRY LEDGER")
                            .editorialEyebrow(EmeraldPalette.vibrant)
                        Text("\(scans.count) Scanned Items")
                            .font(YuckTypography.editorialDisplay)
                            .foregroundStyle(theme.ink)
                    }
                    Spacer()
                    Button {
                        showReports = true
                    } label: {
                        Text("Analytics →")
                            .font(YuckTypography.proseStrong)
                            .foregroundStyle(EmeraldPalette.vibrant)
                            .padding(.vertical, 8)
                    }
                }

                HStack(spacing: 10) {
                    YuckIconView(icon: .searchLens, size: 16, color: theme.subtleInk)
                    TextField("Filter pantry by name or brand...", text: $searchQuery)
                        .font(YuckTypography.proseSmall)
                }
                .padding(.vertical, 8)
                .overlay(alignment: .bottom) { HairlineRule() }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 16) {
                        ForEach(PantryFilter.allCases, id: \.self) { f in
                            let selected = filter == f
                            Button {
                                filter = f
                            } label: {
                                VStack(spacing: 4) {
                                    Text(f.rawValue)
                                        .font(YuckTypography.nunito(13, weight: selected ? .extraBold : .semiBold))
                                        .foregroundStyle(selected ? theme.ink : theme.subtleInk)
                                    Rectangle()
                                        .fill(selected ? EmeraldPalette.vibrant : .clear)
                                        .frame(height: 2)
                                }
                                .padding(.top, 10)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            if filteredScans.isEmpty {
                VStack(spacing: 16) {
                    Spacer()
                    EditorialSpotArt(name: "art_empty_pantry_jar", size: 112)
                    Text("No matching scans yet")
                        .font(YuckTypography.subheadline)
                        .foregroundStyle(theme.ink)
                    EditorialPrimaryButton(title: "Scan New Product", icon: .scanFrame) {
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
                            AccentRailRow(
                                railColor: theme.verdictColor(for: rec.score),
                                eyebrow: "\(rec.categoryBucket.uppercased()) · \(rec.brand.isEmpty ? "PRODUCT" : rec.brand.uppercased())",
                                title: rec.productName,
                                subtitle: rec.roast
                            ) {
                                HStack(spacing: 8) {
                                    if rec.isFavorite {
                                        YuckIconView(icon: .heartSave, size: 14, color: EmeraldPalette.vibrant)
                                    }
                                    Text("\(rec.score)")
                                        .font(YuckTypography.tabularNumber)
                                        .foregroundStyle(theme.verdictColor(for: rec.score))
                                }
                            }
                        }
                        .listRowBackground(theme.canvas)
                        .listRowSeparator(.hidden)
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
                                Label("Favorite", systemImage: "heart")
                            }
                            .tint(EmeraldPalette.vibrant)
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .background(theme.canvas)
        .sheet(isPresented: $showReports) {
            PantryReportsView()
        }
    }
}
