import SwiftUI
import SwiftData

struct NotFoundSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \ScanRecord.scannedAt, order: .reverse) private var scans: [ScanRecord]

    let barcode: String

    @State private var selectedCategory: ProductCategory? = .food
    @State private var productName: String = ""
    @State private var ingredientsText: String = ""
    @State private var showIngredientsField: Bool = false
    @State private var showManualForm: Bool = false
    @State private var validationError: String? = nil

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Barcode not in database")
                            .font(YuckTypography.sectionHeadline)
                            .foregroundStyle(theme.ink)
                        Text("Barcode #\(barcode)")
                            .font(YuckTypography.caption)
                            .foregroundStyle(theme.subtleInk)
                    }
                    Spacer()
                    Button {
                        appState.pendingNotFoundBarcode = nil
                        dismiss()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(theme.softBand)
                                .frame(width: 34, height: 34)
                            YuckIconView(icon: .closeCross, size: 13, color: theme.subtleInk)
                        }
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(TactilePressStyle())
                    .accessibilityLabel("Close")
                }

                // Single 1-Tap Primary Action: Instant Back-of-Pack Label OCR
                YuckCard(padding: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Take a quick photo of the nutrition box or ingredients list to get an instant score.")
                            .font(YuckTypography.proseSmall)
                            .foregroundStyle(theme.subtleInk)
                            .fixedSize(horizontal: false, vertical: true)

                        YuckPrimaryButton(
                            title: "Snap Back Label (OCR)",
                            icon: .ocrDocument
                        ) {
                            appState.pendingPostDismissAction = .showScanner(.label)
                            appState.pendingNotFoundBarcode = nil
                            dismiss()
                        }
                    }
                }

                Button {
                    withAnimation(YuckMotion.snappy) {
                        showManualForm.toggle()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(showManualForm ? "Hide manual entry" : "Or type product name manually")
                            .font(YuckTypography.proseSmall)
                            .foregroundStyle(theme.subtleInk)
                        Image(systemName: showManualForm ? "chevron.up" : "chevron.down")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(theme.subtleInk)
                    }
                    .frame(minHeight: 44)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if showManualForm {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("1. Choose product type")
                            .font(YuckTypography.caption)
                            .foregroundStyle(EmeraldPalette.vibrant)

                        categoryOption(
                            category: .food,
                            icon: .appleWhole,
                            title: "Food & Drinks",
                            subtitle: "Snacks, groceries, beverages & pantry items"
                        )
                        categoryOption(
                            category: .cosmetic,
                            icon: .cosmeticDrop,
                            title: "Beauty & Skincare",
                            subtitle: "Creams, cleansers, shampoos, makeup & personal care"
                        )
                        categoryOption(
                            category: .other,
                            icon: .pantryJar,
                            title: "Other products",
                            subtitle: "Electronics, clothing, household tools"
                        )
                    }

                    if selectedCategory == .other {
                        YuckCard(padding: 16) {
                            Text("Yuck! currently scores food, beverages, and cosmetic/personal care formulas.")
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(theme.subtleInk)
                        }
                        YuckSecondaryButton(title: "Close") {
                            appState.pendingNotFoundBarcode = nil
                            dismiss()
                        }
                    } else if let cat = selectedCategory {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("2. Enter exact product name")
                                .font(YuckTypography.caption)
                                .foregroundStyle(EmeraldPalette.vibrant)

                            TextField(
                                cat == .cosmetic ? "e.g. CeraVe Moisturizing Cream" : "e.g. Siete Sea Salt Chips",
                                text: $productName
                            )
                            .font(YuckTypography.prose)
                            .foregroundStyle(theme.ink)
                            .padding(.horizontal, 14)
                            .frame(height: 50)
                            .background(theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(theme.hairline, lineWidth: 1)
                            }

                            if !showIngredientsField {
                                Button {
                                    withAnimation(YuckMotion.snappy) { showIngredientsField = true }
                                } label: {
                                    HStack(spacing: 6) {
                                        YuckIconView(icon: .plusAdd, size: 13, color: EmeraldPalette.vibrant)
                                        Text("Add ingredients (optional)")
                                            .font(YuckTypography.caption)
                                            .foregroundStyle(EmeraldPalette.vibrant)
                                    }
                                    .frame(minHeight: 44)
                                }
                                .buttonStyle(.plain)
                            } else {
                                TextField("Paste ingredients list...", text: $ingredientsText, axis: .vertical)
                                    .lineLimit(2...5)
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

                            if let validationError {
                                Text(validationError)
                                    .font(YuckTypography.caption)
                                    .foregroundStyle(theme.badInk)
                            }

                            YuckPrimaryButton(
                                title: "Add & Check Product",
                                icon: .scanFrame,
                                isDisabled: appState.isAnalyzingScan
                            ) {
                                let trimmed = productName.trimmingCharacters(in: .whitespacesAndNewlines)
                                guard trimmed.count >= 3 else {
                                    validationError = "Please enter the full product name (3+ letters)."
                                    return
                                }
                                validationError = nil
                                let ing = ingredientsText.trimmingCharacters(in: .whitespacesAndNewlines)
                                Task {
                                    await appState.submitNotFoundProduct(
                                        barcode: barcode,
                                        name: trimmed,
                                        category: cat,
                                        ingredients: ing.isEmpty ? nil : ing,
                                        modelContext: modelContext,
                                        existingRecords: scans
                                    )
                                }
                            }
                        }
                    }
                }
            }
            .padding(20)
        }
        .background(theme.canvas.ignoresSafeArea())
    }

    private func categoryOption(
        category: ProductCategory,
        icon: YuckIcon,
        title: String,
        subtitle: String
    ) -> some View {
        let isSelected = selectedCategory == category
        return Button {
            withAnimation(YuckMotion.snappy) {
                selectedCategory = category
                validationError = nil
            }
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(isSelected ? EmeraldPalette.vibrant.opacity(0.18) : theme.softBand)
                        .frame(width: 42, height: 42)
                    YuckIconView(icon: icon, size: 19, color: isSelected ? EmeraldPalette.deepForest : theme.subtleInk)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(YuckTypography.listTitle)
                        .foregroundStyle(theme.ink)
                    Text(subtitle)
                        .font(YuckTypography.proseSmall)
                        .foregroundStyle(theme.subtleInk)
                        .lineLimit(2)
                }
                Spacer()
                BotanicalCheckCircle(checked: isSelected)
            }
            .padding(14)
            .background(isSelected ? theme.mistBand : theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(isSelected ? EmeraldPalette.vibrant : theme.hairline, lineWidth: isSelected ? 1.8 : 1)
            }
        }
        .buttonStyle(TactilePressStyle())
    }
}
