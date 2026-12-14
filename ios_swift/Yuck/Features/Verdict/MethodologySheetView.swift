import SwiftUI

struct MethodologySheetView: View {
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("How Yuck! scores products")
                            .font(YuckTypography.screenTitle)
                            .foregroundStyle(theme.ink)
                        Text("Every product is scored from 0 to 100 using published nutrition standards, additive hazard ratings, and ingredient safety rules.")
                            .font(YuckTypography.prose)
                            .foregroundStyle(theme.subtleInk)
                    }

                    YuckCard(background: theme.surface, padding: 16, borderColor: theme.hairline) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Food & beverage weighting")
                                .font(YuckTypography.nunito(16, weight: .bold))
                                .foregroundStyle(theme.ink)

                            weightRow(label: "Nutritional profile", detail: "60% — Sugars, saturated fat, salt (FSA/EFSA > 1.5 g/100 g flagged red), fiber & protein.", accent: EmeraldPalette.vibrant)
                            Divider().overlay(theme.hairline)
                            weightRow(label: "Additives & processing", detail: "30% — E-numbers, artificial sweeteners, synthetic dyes, nitrites, and NOVA processing markers.", accent: theme.warnInk)
                            Divider().overlay(theme.hairline)
                            weightRow(label: "Oil quality & farming", detail: "10% — Refined seed-oil detection, trans fats, and verified organic certifications.", accent: EmeraldPalette.vibrant)
                        }
                    }

                    YuckCard(background: theme.surface, padding: 16, borderColor: theme.hairline) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Skincare & cosmetics (INCI)")
                                .font(YuckTypography.nunito(16, weight: .bold))
                                .foregroundStyle(theme.ink)
                            Text("Cosmetic formulas start at 100 and deduct points for endocrine disruptors, harsh sulfates, sensitizing fragrances, pore-clogging oils, and banned/restricted preservatives, adjusted for your saved skin type.")
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(theme.subtleInk)
                        }
                    }

                    YuckCard(background: theme.warnBand, padding: 16, borderColor: theme.warnInk.opacity(0.35)) {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(theme.warnInk)
                                .padding(.top, 2)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Informational only")
                                    .font(YuckTypography.nunito(15, weight: .bold))
                                    .foregroundStyle(theme.ink)
                                Text("Informational only — always check the physical product label for allergens, reformulations, and medical dietary restrictions.")
                                    .font(YuckTypography.proseSmall)
                                    .foregroundStyle(theme.ink)
                            }
                        }
                    }

                    YuckCard(background: theme.softBand, padding: 16, borderColor: theme.hairline) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Data attribution")
                                .font(YuckTypography.nunito(14, weight: .bold))
                                .foregroundStyle(theme.ink)
                            Text("Product barcodes, ingredients, and nutrition facts are sourced in part from Open Food Facts and Open Beauty Facts under the Open Database License (ODbL 1.0).")
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(theme.subtleInk)
                            if let odfURL = URL(string: "https://world.openfoodfacts.org/terms-of-use") {
                                Link("Open Food Facts ODbL 1.0 terms", destination: odfURL)
                                    .font(YuckTypography.nunito(13, weight: .bold))
                                    .foregroundStyle(theme.interactiveTint)
                                    .padding(.top, 2)
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(theme.canvas.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: {
                        ZStack {
                            Circle().fill(theme.softBand).frame(width: 32, height: 32)
                            YuckIconView(icon: .closeCross, size: 13, color: theme.ink)
                        }
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Close methodology")
                }
            }
        }
    }

    private func weightRow(label: String, detail: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(YuckTypography.nunito(14, weight: .bold))
                .foregroundStyle(accent)
            Text(detail)
                .font(YuckTypography.proseSmall)
                .foregroundStyle(theme.subtleInk)
        }
    }
}
