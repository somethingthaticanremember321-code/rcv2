import SwiftUI

struct LearnGuideView: View {
    @Environment(\.emeraldTheme) private var theme
    @State private var query: String = ""
    @State private var selectedSection: Int = 0 // 0 = All, 1 = Food Additives, 2 = Skincare INCI

    private struct GuideEntry: Identifiable {
        let id: String
        let title: String
        let badge: String
        let risk: RiskLevel
        let isCosmetic: Bool
        let summary: String
    }

    private var entries: [GuideEntry] {
        var list: [GuideEntry] = []

        for (code, meta) in AdditiveDatabase.metadataMap.sorted(by: { $0.key < $1.key }) {
            let risk = AdditiveDatabase.riskForCode(code)
            let name = AdditiveDatabase.nameForCode(code)
            list.append(GuideEntry(
                id: "add_\(code)",
                title: "\(code.uppercased()) · \(name)",
                badge: meta.regulatoryStatus,
                risk: risk,
                isCosmetic: false,
                summary: "\(meta.purpose): \(meta.concern)"
            ))
        }

        let cosmeticSamples = [
            "Fragrance", "Parfum", "Propylparaben", "Butylparaben", "Oxybenzone",
            "Sodium Lauryl Sulfate", "DMDM Hydantoin", "Isopropyl Myristate",
            "Niacinamide", "Ceramide NP", "Hyaluronic Acid", "Squalane", "Panthenol"
        ]
        for name in cosmeticSamples {
            let fact = CosmeticDatabase.evaluateIngredient(name)
            list.append(GuideEntry(
                id: "cos_\(name)",
                title: fact.name,
                badge: fact.concerns.contains(.helper) ? "Skin Helper" : "Cosmetic INCI",
                risk: fact.risk,
                isCosmetic: true,
                summary: fact.explanation ?? "Evaluated against skincare sensitivity and endocrine databases."
            ))
        }

        return list.filter { item in
            let matchesTab = (selectedSection == 0)
                || (selectedSection == 1 && !item.isCosmetic)
                || (selectedSection == 2 && item.isCosmetic)
            let matchesQuery = query.isEmpty
                || item.title.localizedCaseInsensitiveContains(query)
                || item.summary.localizedCaseInsensitiveContains(query)
            return matchesTab && matchesQuery
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    YuckIconView(icon: .searchLens, size: 16, color: theme.subtleInk)
                    TextField("Search Red 40, E407, parabens, niacinamide...", text: $query)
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

                SlidingSegmentControl(
                    options: [(0, "All"), (1, "Food"), (2, "Beauty")],
                    selection: $selectedSection
                )

                ForEach(entries) { entry in
                    YuckCard(padding: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(alignment: .top, spacing: 8) {
                                Circle()
                                    .fill(riskColor(entry.risk))
                                    .frame(width: 9, height: 9)
                                    .padding(.top, 6)
                                Text(entry.title)
                                    .font(YuckTypography.listTitle)
                                    .foregroundStyle(theme.ink)
                                Spacer()
                                Text(entry.badge)
                                    .font(YuckTypography.nunito(10.5, weight: .bold))
                                    .foregroundStyle(riskColor(entry.risk))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(riskColor(entry.risk).opacity(0.12))
                                    .clipShape(Capsule())
                            }
                            Text(entry.summary)
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(theme.subtleInk)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            .padding(20)
        }
        .background(theme.canvas.ignoresSafeArea())
        .navigationTitle("Ingredients Guide")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func riskColor(_ risk: RiskLevel) -> Color {
        switch risk {
        case .high: return theme.badInk
        case .moderate: return theme.warnInk
        case .limited: return EmeraldPalette.scoreGood
        case .none: return EmeraldPalette.vibrant
        }
    }
}
