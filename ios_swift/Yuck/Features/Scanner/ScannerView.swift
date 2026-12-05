import SwiftUI
import SwiftData
import PhotosUI
import AVFoundation

struct ScannerView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \ScanRecord.scannedAt, order: .reverse) private var scans: [ScanRecord]

    @State private var isTorchOn: Bool = false
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var showCameraLabelSnap: Bool = false
    @State private var showSearchSheet: Bool = false
    @State private var showPasteIngredients: Bool = false
    @State private var pastedText: String = ""
    @State private var isProcessingOCR: Bool = false
    @State private var scanHaptic: Int = 0

    var body: some View {
        @Bindable var bindable = appState

        let notFoundInScannerBinding = Binding<Bool>(
            get: { appState.pendingNotFoundBarcode != nil },
            set: { if !$0 { appState.pendingNotFoundBarcode = nil } }
        )

        ZStack {
            // Live camera stays visible underneath in both Barcode & Scan Label modes (just like Android ScannerScreen!)
            Group {
                if VisionBarcodeView.isScannerSupported &&
                    AVCaptureDevice.authorizationStatus(for: .video) == .authorized {
                    VisionBarcodeView(
                        onDetectedBarcode: { code in
                            guard appState.scannerMode == .barcode else { return }
                            scanHaptic += 1
                            Task {
                                await appState.scanBarcode(code, modelContext: modelContext, existingRecords: scans)
                            }
                        },
                        isTorchOn: $isTorchOn
                    )
                    .ignoresSafeArea()
                } else {
                    Color(hex: 0x091612).ignoresSafeArea()
                }
            }

            // Soft vignette overlay
            LinearGradient(
                colors: [Color.black.opacity(0.45), .clear, Color.black.opacity(0.65)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                // Clean Top Chrome (Close · Search · Torch)
                HStack(spacing: 12) {
                    Button {
                        VisionBarcodeView.applyTorch(false)
                        dismiss()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.16))
                                .frame(width: 42, height: 42)
                            YuckIconView(icon: .closeCross, size: 16, color: .white)
                        }
                    }
                    .buttonStyle(TactilePressStyle())

                    Spacer()

                    Button {
                        showSearchSheet = true
                    } label: {
                        HStack(spacing: 6) {
                            YuckIconView(icon: .searchLens, size: 15, color: .white)
                            Text("Type Name")
                                .font(YuckTypography.caption)
                                .foregroundStyle(.white)
                        }
                        .padding(.horizontal, 14)
                        .frame(height: 40)
                        .background(Color.white.opacity(0.16))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(TactilePressStyle())

                    Button {
                        isTorchOn.toggle()
                        VisionBarcodeView.applyTorch(isTorchOn)
                    } label: {
                        ZStack {
                            Circle()
                                .fill(isTorchOn ? EmeraldPalette.vibrant : Color.white.opacity(0.16))
                                .frame(width: 42, height: 42)
                            YuckIconView(icon: .torchBolt, size: 17, color: .white)
                        }
                    }
                    .buttonStyle(TactilePressStyle())
                    .accessibilityLabel("Toggle Torch")
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)

                Spacer()

                // Center Aim Frame
                if appState.scannerMode == .barcode {
                    if VisionBarcodeView.isScannerSupported &&
                        AVCaptureDevice.authorizationStatus(for: .video) == .authorized {
                        PulsingScanReticle()
                    } else {
                        VStack(spacing: 14) {
                            FloatingSpotArt(name: "art_scan_barcode_beam", size: 122, breathing: true)
                            Text("Point at any food or cosmetic barcode")
                                .font(YuckTypography.subheadline)
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.center)
                            Text("Or tap 'Scan Label' below for back ingredients.")
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(.white.opacity(0.76))
                        }
                        .padding(.horizontal, 32)
                    }
                } else {
                    VStack(spacing: 14) {
                        FloatingSpotArt(name: "art_scan_ocr_lens", size: 112, breathing: true)
                        Text("Capture the Nutrition Facts or Ingredients List")
                            .font(YuckTypography.subheadline)
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                        Text("Works for snacks, groceries & cosmetic INCI labels.")
                            .font(YuckTypography.proseSmall)
                            .foregroundStyle(.white.opacity(0.76))
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 32)
                }

                Spacer()

                // Android-Style Floating Bottom Controls (ScannerModeOverlay)
                VStack(spacing: 12) {
                    if appState.scannerMode == .label {
                        HStack(spacing: 10) {
                            Button {
                                if CameraPhotoPicker.isCameraAvailable {
                                    showCameraLabelSnap = true
                                } else {
                                    showPasteIngredients = true
                                }
                            } label: {
                                HStack(spacing: 8) {
                                    YuckIconView(icon: .ocrDocument, size: 18, color: .black)
                                    Text("Snap Label Photo")
                                        .font(YuckTypography.nunito(14.5, weight: .extraBold))
                                        .foregroundStyle(.black)
                                }
                                .padding(.horizontal, 20)
                                .frame(height: 48)
                                .background(EmeraldPalette.mintWhisper)
                                .clipShape(Capsule())
                                .shadow(color: EmeraldPalette.mintWhisper.opacity(0.35), radius: 12, y: 4)
                            }
                            .buttonStyle(TactilePressStyle())

                            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                                ZStack {
                                    Circle()
                                        .fill(Color.white.opacity(0.18))
                                        .frame(width: 48, height: 48)
                                    YuckIconView(icon: .photoLibrary, size: 19, color: .white)
                                }
                            }
                            .buttonStyle(TactilePressStyle())
                            .accessibilityLabel("Choose Label Photo")

                            Button {
                                showPasteIngredients = true
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(Color.white.opacity(0.18))
                                        .frame(width: 48, height: 48)
                                    YuckIconView(icon: .plusAdd, size: 18, color: .white)
                                }
                            }
                            .buttonStyle(TactilePressStyle())
                            .accessibilityLabel("Paste Ingredients")
                        }
                    } else if let latest = scans.first {
                        Button {
                            appState.pendingVerdictRecord = latest
                            dismiss()
                        } label: {
                            HStack(spacing: 10) {
                                ProductThumbView(
                                    productName: latest.productName,
                                    categoryBucket: latest.categoryBucket,
                                    isCosmetic: latest.isCosmetic,
                                    imageURL: latest.decodedFacts?.imageURL,
                                    size: 40
                                )
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(latest.productName)
                                        .font(YuckTypography.nunito(14.5, weight: .bold))
                                        .foregroundStyle(theme.ink)
                                        .lineLimit(2)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Text("Last scanned · Tap to open")
                                        .font(YuckTypography.caption)
                                        .foregroundStyle(theme.subtleInk)
                                }
                                Spacer(minLength: 4)
                                YuckScoreBadge(score: latest.score, showLabel: false)
                            }
                            .padding(12)
                            .background(theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .shadow(color: .black.opacity(0.24), radius: 12, y: 5)
                        }
                        .buttonStyle(TactilePressStyle())
                    }

                    // Barcode | Scan Label Capsule Toggle
                    SlidingSegmentControl(
                        options: [
                            (.barcode, appState.t("scan_barcode")),
                            (.label, appState.t("scan_ocr")),
                        ],
                        selection: $bindable.scannerMode,
                        darkTrack: true
                    )
                    .frame(maxWidth: 260)

                    Text(
                        appState.scannerMode == .label
                            ? "No barcode? Snap or upload the ingredients label."
                            : "No barcode? Tap Label above to scan ingredients"
                    )
                    .font(YuckTypography.caption)
                    .foregroundStyle(.white.opacity(0.82))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(Color.black.opacity(0.42))
                    .clipShape(Capsule())
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 22)
            }

            if appState.isAnalyzingScan || isProcessingOCR {
                VStack(spacing: 14) {
                    TypingDotsWave()
                    Text(isProcessingOCR ? "Reading label..." : "Looking up product...")
                        .font(YuckTypography.proseStrong)
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 26)
                .padding(.vertical, 20)
                .background(EmeraldPalette.deepForest.opacity(0.95))
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .shadow(color: .black.opacity(0.35), radius: 20)
            }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: scanHaptic)
        .fullScreenCover(isPresented: $showCameraLabelSnap) {
            CameraPhotoPicker { img in
                Task { await handleCapturedUIImage(img) }
            }
            .ignoresSafeArea()
        }
        .sheet(isPresented: $showSearchSheet) {
            SearchSheetView()
                .presentationDetents([.large])
        }
        .sheet(isPresented: $showPasteIngredients) {
            NavigationStack {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Paste any food or cosmetic ingredient list below to analyze it cleanly.")
                        .font(YuckTypography.proseSmall)
                        .foregroundStyle(theme.subtleInk)
                    TextEditor(text: $pastedText)
                        .font(YuckTypography.prose)
                        .frame(minHeight: 160)
                        .padding(12)
                        .background(theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(theme.hairline, lineWidth: 1)
                        }
                    Spacer()
                    YuckPrimaryButton(
                        title: "Check Ingredients",
                        isDisabled: pastedText.trimmingCharacters(in: .whitespacesAndNewlines).count < 6
                    ) {
                        let q = pastedText
                        showPasteIngredients = false
                        Task {
                            await appState.scanLabelOCR(q, modelContext: modelContext, existingRecords: scans)
                        }
                    }
                }
                .padding(20)
                .background(theme.canvas.ignoresSafeArea())
                .navigationTitle("Ingredients Check")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Close") { showPasteIngredients = false }
                            .foregroundStyle(EmeraldPalette.vibrant)
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }
        .sheet(item: $bindable.pendingLabelPrompt) { prompt in
            ScanLabelPromptSheet(prompt: prompt)
                .presentationDetents([.large])
        }
        .sheet(isPresented: notFoundInScannerBinding) {
            if let code = appState.pendingNotFoundBarcode {
                NotFoundSheet(barcode: code)
                    .presentationDetents([.large])
            }
        }
        .onChange(of: selectedPhotoItem) { _, newItem in
            guard let newItem else { return }
            Task {
                await handlePickedPhoto(newItem)
            }
        }
    }

    private func handlePickedPhoto(_ item: PhotosPickerItem) async {
        isProcessingOCR = true
        defer { isProcessingOCR = false }
        if let data = try? await item.loadTransferable(type: Data.self),
           let uiImage = UIImage(data: data) {
            await handleCapturedUIImage(uiImage)
        }
    }

    private func handleCapturedUIImage(_ uiImage: UIImage) async {
        isProcessingOCR = true
        let text = await LabelOCRProcessor.extractText(from: uiImage)
        isProcessingOCR = false
        if text.trimmingCharacters(in: .whitespacesAndNewlines).count < 4 {
            appState.scanErrorMessage = "No readable ingredient text found in that photo."
        } else {
            await appState.scanLabelOCR(text, modelContext: modelContext, existingRecords: scans)
        }
    }
}
