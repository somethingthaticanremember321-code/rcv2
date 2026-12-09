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
                    Color.black.ignoresSafeArea()
                }
            }

            LinearGradient(
                colors: [Color.black.opacity(0.45), .clear, Color.black.opacity(0.55)],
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
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(Color.white.opacity(0.16))
                            .clipShape(Circle())
                    }
                    .buttonStyle(TactilePressStyle())

                    Spacer()

                    Button {
                        showSearchSheet = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 14, weight: .semibold))
                            Text("Search name")
                                .font(YuckTypography.caption)
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .frame(height: 38)
                        .background(Color.white.opacity(0.16))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(TactilePressStyle())

                    Button {
                        isTorchOn.toggle()
                        VisionBarcodeView.applyTorch(isTorchOn)
                    } label: {
                        Image(systemName: isTorchOn ? "bolt.fill" : "bolt")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(isTorchOn ? EmeraldPalette.vibrant : Color.white.opacity(0.16))
                            .clipShape(Circle())
                    }
                    .buttonStyle(TactilePressStyle())
                    .accessibilityLabel("Toggle Torch")
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)

                Spacer()

                // Minimalist Reticle / Guide (Zero cartoon art!)
                if appState.scannerMode == .barcode {
                    if VisionBarcodeView.isScannerSupported &&
                        AVCaptureDevice.authorizationStatus(for: .video) == .authorized {
                        PulsingScanReticle()
                    } else {
                        VStack(spacing: 14) {
                            Image(systemName: "barcode.viewfinder")
                                .font(.system(size: 56, weight: .light))
                                .foregroundStyle(.white.opacity(0.88))
                            Text("Point at any food or cosmetic barcode")
                                .font(YuckTypography.subheadline)
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.horizontal, 32)
                    }
                } else {
                    VStack(spacing: 14) {
                        Image(systemName: "doc.text.viewfinder")
                            .font(.system(size: 54, weight: .light))
                            .foregroundStyle(.white.opacity(0.88))
                        Text("Capture the Nutrition Facts or Ingredients")
                            .font(YuckTypography.subheadline)
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                        Text("Works for food labels & cosmetic INCI lists.")
                            .font(YuckTypography.proseSmall)
                            .foregroundStyle(.white.opacity(0.76))
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 32)
                }

                Spacer()

                // Yuka-Style Bottom Dock: Mode Switcher + Live Peek Card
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
                                    Image(systemName: "camera.fill")
                                        .font(.system(size: 16, weight: .semibold))
                                    Text("Snap Label Photo")
                                        .font(YuckTypography.nunito(14.5, weight: .bold))
                                }
                                .foregroundStyle(.white)
                                .padding(.horizontal, 20)
                                .frame(height: 46)
                                .background(EmeraldPalette.vibrant)
                                .clipShape(Capsule())
                            }
                            .buttonStyle(TactilePressStyle())

                            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                                Image(systemName: "photo.on.rectangle")
                                    .font(.system(size: 17, weight: .medium))
                                    .foregroundStyle(.white)
                                    .frame(width: 46, height: 46)
                                    .background(Color.white.opacity(0.18))
                                    .clipShape(Circle())
                            }
                            .buttonStyle(TactilePressStyle())
                            .accessibilityLabel("Choose Label Photo")

                            Button {
                                showPasteIngredients = true
                            } label: {
                                Image(systemName: "square.and.pencil")
                                    .font(.system(size: 17, weight: .medium))
                                    .foregroundStyle(.white)
                                    .frame(width: 46, height: 46)
                                    .background(Color.white.opacity(0.18))
                                    .clipShape(Circle())
                            }
                            .buttonStyle(TactilePressStyle())
                            .accessibilityLabel("Paste Ingredients")
                        }
                    }

                    // Barcode | Label Capsule Toggle
                    SlidingSegmentControl(
                        options: [
                            (.barcode, appState.t("scan_barcode")),
                            (.label, appState.t("scan_ocr")),
                        ],
                        selection: $bindable.scannerMode,
                        darkTrack: true
                    )
                    .frame(maxWidth: 240)

                    // Yuka-Signature Live Scan Peek Card
                    if appState.scannerMode == .barcode, let peek = appState.scannerPeekRecord ?? scans.first {
                        Button {
                            appState.openPeekRecord(peek)
                        } label: {
                            HStack(spacing: 12) {
                                ProductThumbView(
                                    productName: peek.productName,
                                    categoryBucket: peek.categoryBucket,
                                    isCosmetic: peek.isCosmetic,
                                    imageURL: peek.decodedFacts?.imageURL,
                                    size: 50
                                )

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(peek.productName)
                                        .font(YuckTypography.nunito(15.5, weight: .bold))
                                        .foregroundStyle(theme.ink)
                                        .lineLimit(2)
                                        .fixedSize(horizontal: false, vertical: true)

                                    HStack(spacing: 5) {
                                        Circle()
                                            .fill(theme.verdictColor(for: peek.score))
                                            .frame(width: 8, height: 8)
                                        Text("\(peek.score)/100 · \(theme.plainVerdictLabel(for: peek.score))")
                                            .font(YuckTypography.nunito(12, weight: .semiBold))
                                            .foregroundStyle(theme.ink)
                                            .lineLimit(1)
                                            .fixedSize(horizontal: true, vertical: false)
                                        if !peek.brand.isEmpty {
                                            Text("· \(peek.brand)")
                                                .font(YuckTypography.nunito(12, weight: .medium))
                                                .foregroundStyle(theme.subtleInk)
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.85)
                                                .truncationMode(.tail)
                                        }
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)

                                Spacer(minLength: 4)

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(theme.subtleInk)
                            }
                            .padding(14)
                            .background(theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .shadow(color: .black.opacity(0.24), radius: 12, y: 4)
                        }
                        .buttonStyle(TactilePressStyle())
                    } else {
                        Text(
                            appState.scannerMode == .label
                                ? "Snap or upload the back ingredients list"
                                : "No barcode? Tap Label above to scan ingredients"
                        )
                        .font(YuckTypography.caption)
                        .foregroundStyle(.white.opacity(0.8))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(Color.black.opacity(0.45))
                        .clipShape(Capsule())
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 22)
            }

            if appState.isAnalyzingScan || isProcessingOCR {
                VStack(spacing: 12) {
                    ProgressView()
                        .tint(.white)
                    Text(isProcessingOCR ? "Reading label..." : "Looking up product...")
                        .font(YuckTypography.proseStrong)
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 26)
                .padding(.vertical, 20)
                .background(Color.black.opacity(0.84))
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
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
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(theme.hairline, lineWidth: 0.75)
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
