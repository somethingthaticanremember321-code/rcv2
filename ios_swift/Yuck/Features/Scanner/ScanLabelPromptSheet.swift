import SwiftUI
import SwiftData
import PhotosUI

struct ScanLabelPromptSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \ScanRecord.scannedAt, order: .reverse) private var scans: [ScanRecord]

    let prompt: PendingLabelPrompt

    @State private var showCameraPicker: Bool = false
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var isReadingLabel: Bool = false
    @State private var ocrError: String? = nil

    private var isCosmetic: Bool {
        prompt.facts.category == .cosmetic
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                HStack {
                    Spacer()
                    Button {
                        appState.pendingLabelPrompt = nil
                        dismiss()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(theme.softBand)
                                .frame(width: 34, height: 34)
                            YuckIconView(icon: .closeCross, size: 13, color: theme.subtleInk)
                        }
                    }
                    .buttonStyle(TactilePressStyle())
                }
                .padding(.bottom, -6)

                // Icon / Product Preview
                ZStack {
                    Circle()
                        .fill((isCosmetic ? EmeraldPalette.vibrant : EmeraldPalette.deepForest).opacity(0.14))
                        .frame(width: 72, height: 72)
                    if prompt.facts.imageURL != nil {
                        ProductThumbView(
                            productName: prompt.facts.name,
                            categoryBucket: isCosmetic ? "Skincare" : "Food",
                            isCosmetic: isCosmetic,
                            imageURL: prompt.facts.imageURL,
                            size: 64
                        )
                    } else {
                        YuckIconView(
                            icon: isCosmetic ? .cosmeticDrop : .ocrDocument,
                            size: 30,
                            color: isCosmetic ? EmeraldPalette.vibrant : EmeraldPalette.deepForest
                        )
                    }
                }

                VStack(spacing: 8) {
                    Text(isCosmetic ? "Scan the Back Ingredients (INCI)" : "Scan the Nutrition & Ingredients")
                        .font(YuckTypography.sectionHeadline)
                        .foregroundStyle(theme.ink)
                        .multilineTextAlignment(.center)

                    Text(prompt.facts.name)
                        .font(YuckTypography.caption)
                        .foregroundStyle(theme.ink)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(theme.softBand)
                        .clipShape(Capsule())
                        .lineLimit(1)

                    Text(
                        isCosmetic
                            ? "We don't have the full cosmetic formula yet. Snap the back INCI ingredient list so we don't guess."
                            : "We don't have the full label for this item yet. Snap the nutrition facts or ingredients so we don't spread misinformation."
                    )
                    .font(YuckTypography.proseSmall)
                    .foregroundStyle(theme.subtleInk)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                }

                // What to look for Checklist Card
                YuckCard(padding: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 6) {
                            YuckIconView(icon: .searchLens, size: 14, color: EmeraldPalette.vibrant)
                            Text("What to capture")
                                .font(YuckTypography.caption)
                                .foregroundStyle(theme.ink)
                        }

                        tipRow(
                            isCosmetic
                                ? "Point at the 'Ingredients' / INCI block on the back"
                                : "Capture both the Nutrition Facts box and Ingredients list"
                        )
                        tipRow(
                            isCosmetic
                                ? "Includes actives, fragrance, parabens, sulfates & preservatives"
                                : "Good lighting and steady focus read text accurately"
                        )
                    }
                }

                if let ocrError {
                    Text(ocrError)
                        .font(YuckTypography.caption)
                        .foregroundStyle(theme.badInk)
                        .multilineTextAlignment(.center)
                }

                if isReadingLabel {
                    HStack(spacing: 10) {
                        TypingDotsWave()
                        Text("Reading label...")
                            .font(YuckTypography.proseStrong)
                            .foregroundStyle(theme.ink)
                    }
                    .padding(.vertical, 8)
                }

                // Actions
                VStack(spacing: 10) {
                    YuckPrimaryButton(
                        title: "Take Photo of Label",
                        icon: .ocrDocument,
                        isDisabled: isReadingLabel
                    ) {
                        if CameraPhotoPicker.isCameraAvailable {
                            showCameraPicker = true
                        } else {
                            ocrError = "Camera unavailable here — choose a photo from your library below."
                        }
                    }

                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        HStack(spacing: 8) {
                            YuckIconView(icon: .photoLibrary, size: 17, color: theme.ink)
                            Text("Choose from Photos")
                                .font(YuckTypography.proseStrong)
                                .foregroundStyle(theme.ink)
                        }
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(theme.hairline, lineWidth: 1)
                        }
                    }
                    .buttonStyle(TactilePressStyle())
                    .disabled(isReadingLabel)

                    Button {
                        Task {
                            await appState.continueWithEstimate(modelContext: modelContext, existingRecords: scans)
                            dismiss()
                        }
                    } label: {
                        Text("Continue with limited estimate (capped score)")
                            .font(YuckTypography.proseSmall)
                            .foregroundStyle(theme.subtleInk)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.plain)
                    .disabled(isReadingLabel)
                }
            }
            .padding(20)
        }
        .background(theme.canvas.ignoresSafeArea())
        .fullScreenCover(isPresented: $showCameraPicker) {
            CameraPhotoPicker { img in
                Task { await processImage(img) }
            }
            .ignoresSafeArea()
        }
        .onChange(of: selectedPhotoItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    await processImage(img)
                }
            }
        }
    }

    private func tipRow(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            YuckIconView(icon: .checkMark, size: 13, color: EmeraldPalette.vibrant)
                .padding(.top, 3)
            Text(text)
                .font(YuckTypography.proseSmall)
                .foregroundStyle(theme.subtleInk)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func processImage(_ image: UIImage) async {
        isReadingLabel = true
        ocrError = nil
        let text = await LabelOCRProcessor.extractText(from: image)
        isReadingLabel = false

        guard text.trimmingCharacters(in: .whitespacesAndNewlines).count >= 4 else {
            ocrError = "Couldn't read enough text. Try closer in brighter light."
            return
        }

        await appState.enrichPendingWithLabelOCR(text, modelContext: modelContext, existingRecords: scans)
        dismiss()
    }
}
