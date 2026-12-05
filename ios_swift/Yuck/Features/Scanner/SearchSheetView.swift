import SwiftUI
import SwiftData

struct SearchSheetView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \ScanRecord.scannedAt, order: .reverse) private var scans: [ScanRecord]

    @State private var query: String = ""
    @State private var ingredients: String = ""
    @State private var showIngredients: Bool = false
    @State private var suggestions: [ProductSearchSuggestion] = []
    @State private var isSearching: Bool = false
    @State private var searchTask: Task<Void, Never>? = nil

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                // Search Box
                HStack(spacing: 10) {
                    YuckIconView(icon: .searchLens, size: 17, color: theme.subtleInk)
                    TextField("Search food, drink or skincare...", text: $query)
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.ink)
                        .submitLabel(.search)
                        .onSubmit { submitName() }

                    if isSearching {
                        ProgressView().tint(EmeraldPalette.vibrant)
                    } else if !query.isEmpty {
                        Button {
                            query = ""
                            suggestions = []
                        } label: {
                            YuckIconView(icon: .closeCross, size: 13, color: theme.subtleInk)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .frame(height: 50)
                .background(theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(theme.hairline, lineWidth: 1)
                }

                // Optional Ingredients Expander
                if !showIngredients {
                    HStack {
                        Button {
                            withAnimation(YuckMotion.snappy) { showIngredients = true }
                        } label: {
                            HStack(spacing: 6) {
                                YuckIconView(icon: .plusAdd, size: 14, color: EmeraldPalette.vibrant)
                                Text("Add ingredients (optional)")
                                    .font(YuckTypography.caption)
                                    .foregroundStyle(EmeraldPalette.vibrant)
                            }
                        }
                        .buttonStyle(.plain)
                        Spacer()
                    }
                } else {
                    TextField("Paste ingredients list...", text: $ingredients, axis: .vertical)
                        .lineLimit(2...4)
                        .font(YuckTypography.proseSmall)
                        .foregroundStyle(theme.ink)
                        .padding(12)
                        .background(theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(theme.hairline, lineWidth: 1)
                        }
                }

                // Suggestions List with Real Product Images
                if !suggestions.isEmpty {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 8) {
                            ForEach(suggestions) { item in
                                Button {
                                    dismiss()
                                    Task {
                                        if !item.barcode.isEmpty {
                                            await appState.scanBarcode(item.barcode, modelContext: modelContext, existingRecords: scans)
                                        } else {
                                            await appState.scanProductName(
                                                item.name,
                                                categoryOverride: item.isCosmetic ? .cosmetic : .food,
                                                modelContext: modelContext,
                                                existingRecords: scans
                                            )
                                        }
                                    }
                                } label: {
                                    HStack(spacing: 12) {
                                        ProductThumbView(
                                            productName: item.name,
                                            categoryBucket: item.isCosmetic ? "Skincare" : "Food",
                                            isCosmetic: item.isCosmetic,
                                            imageURL: item.imageURL,
                                            size: 46
                                        )
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(item.name)
                                                .font(YuckTypography.listTitle)
                                                .foregroundStyle(theme.ink)
                                                .lineLimit(2)
                                            Text(item.brand.isEmpty ? (item.isCosmetic ? "Beauty" : "Food") : "\(item.brand) · \(item.isCosmetic ? "Beauty" : "Food")")
                                                .font(YuckTypography.caption)
                                                .foregroundStyle(theme.subtleInk)
                                                .lineLimit(1)
                                        }
                                        Spacer()
                                        YuckIconView(icon: .arrowRight, size: 14, color: theme.subtleInk)
                                    }
                                    .padding(12)
                                    .background(theme.card)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .stroke(theme.hairline, lineWidth: 1)
                                    }
                                }
                                .buttonStyle(TactilePressStyle())
                            }
                        }
                    }
                } else {
                    Spacer()
                }

                YuckPrimaryButton(
                    title: "Analyze Product",
                    icon: .scanFrame,
                    isDisabled: query.trimmingCharacters(in: .whitespacesAndNewlines).count < 2
                ) {
                    submitName()
                }
            }
            .padding(20)
            .background(theme.canvas.ignoresSafeArea())
            .navigationTitle("Search Products")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(EmeraldPalette.vibrant)
                }
            }
            .onChange(of: query) { _, newValue in
                debounceSearch(newValue)
            }
        }
    }

    private func debounceSearch(_ text: String) {
        searchTask?.cancel()
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.count >= 2 else {
            suggestions = []
            isSearching = false
            return
        }
        searchTask = Task {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            isSearching = true
            let hits = await ProductLookupService.searchProductsByName(clean, limit: 8)
            guard !Task.isCancelled else { return }
            isSearching = false
            suggestions = hits
        }
    }

    private func submitName() {
        let clean = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.count >= 2 else { return }
        let ing = ingredients.trimmingCharacters(in: .whitespacesAndNewlines)
        dismiss()
        Task {
            await appState.scanProductName(
                clean,
                ingredients: ing.isEmpty ? nil : ing,
                modelContext: modelContext,
                existingRecords: scans
            )
        }
    }
}
