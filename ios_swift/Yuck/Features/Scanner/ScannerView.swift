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
    @State private var manualQuery: String = ""
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var isProcessingOCR: Bool = false
    @State private var scanHaptic: Int = 0

    var body: some View {
        @Bindable var bindable = appState

        ZStack {
            theme.canvas.ignoresSafeArea()

            VStack(spacing: 0) {
                // Top Chrome
                HStack {
                    Button {
                        VisionBarcodeView.applyTorch(false)
                        dismiss()
                    } label: {
                        YuckIconView(icon: .closeCross, size: 19, color: theme.ink)
                            .frame(width: 44, height: 44)
                    }
                    Spacer()
                    EditorialSegmentedRail(
                        options: [
                            (.barcode, appState.t("scan_barcode")),
                            (.ocr, appState.t("scan_ocr")),
                            (.compare, appState.t("scan_compare")),
                        ],
                        selection: $bindable.scannerMode
                    )
                    .frame(maxWidth: 250)
                    Spacer()
                    Button {
                        isTorchOn.toggle()
                        VisionBarcodeView.applyTorch(isTorchOn)
                    } label: {
                        YuckIconView(icon: .torchBolt, size: 19, color: isTorchOn ? EmeraldPalette.vibrant : theme.subtleInk)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Toggle Torch")
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 6)

                switch appState.scannerMode {
                case .barcode:
                    barcodeModeBody
                case .ocr:
                    ocrModeBody
                case .compare:
                    ShelfCompareView()
                }
            }

            if appState.isAnalyzingScan || isProcessingOCR {
                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.3)
                        .tint(EmeraldPalette.mintWhisper)
                    Text(isProcessingOCR ? "Reading label with Apple Vision..." : "Decoding ingredients & running Shield...")
                        .font(YuckTypography.proseStrong)
                        .foregroundStyle(.white)
                }
                .padding(28)
                .background(EmeraldPalette.deepForest.opacity(0.95))
                .clipShape(RoundedRectangle(cornerRadius: 4))
            }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: scanHaptic)
        .onChange(of: selectedPhotoItem) { _, newItem in
            guard let newItem else { return }
            Task {
                await handlePickedPhoto(newItem)
            }
        }
    }

    private var barcodeModeBody: some View {
        VStack(spacing: 0) {
            ZStack {
                if VisionBarcodeView.isScannerSupported &&
                    AVCaptureDevice.authorizationStatus(for: .video) == .authorized {
                    VisionBarcodeView(
                        onDetectedBarcode: { code in
                            scanHaptic += 1
                            Task {
                                await appState.scanBarcode(code, modelContext: modelContext, existingRecords: scans)
                            }
                        },
                        isTorchOn: $isTorchOn
                    )
                } else {
                    EditorialBand(background: theme.softBand, verticalPadding: 34) {
                        VStack(spacing: 14) {
                            EditorialSpotArt(name: "art_scan_barcode_beam", size: 120)
                            Text("Live Camera Ready on Physical iPhone")
                                .font(YuckTypography.subheadline)
                                .foregroundStyle(theme.ink)
                            Text("Grant camera permission in Settings or enter any barcode / product name below.")
                                .font(YuckTypography.proseSmall)
                                .multilineTextAlignment(.center)
                                .foregroundStyle(theme.subtleInk)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }

                // Minimalist botanical corner viewfinder frame
                if VisionBarcodeView.isScannerSupported &&
                    AVCaptureDevice.authorizationStatus(for: .video) == .authorized {
                    YuckIconView(icon: .scanFrame, size: 180, color: EmeraldPalette.mintWhisper.opacity(0.9), lineWidth: 2.2)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Bottom hairline quick entry & sample shortcuts
            EditorialBand(background: theme.canvas, verticalPadding: 16) {
                HStack(spacing: 12) {
                    TextField("Type barcode digits or product name...", text: $manualQuery)
                        .font(YuckTypography.prose)
                        .padding(.vertical, 10)
                        .overlay(alignment: .bottom) { HairlineRule() }
                        .submitLabel(.search)
                        .onSubmit { submitManual() }

                    Button("Go", action: submitManual)
                        .font(YuckTypography.ctaLabel)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .frame(height: 42)
                        .background(EmeraldPalette.deepForest)
                        .clipShape(Capsule())
                }
            }
        }
    }

    private var ocrModeBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                EditorialBand(background: theme.softBand) {
                    HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("APPLE VISION BACK-LABEL OCR")
                                .editorialEyebrow(EmeraldPalette.vibrant)
                            Text("Read any ingredient panel — even without a barcode.")
                                .font(YuckTypography.sectionHeadline)
                                .foregroundStyle(theme.ink)
                        }
                        Spacer()
                        EditorialSpotArt(name: "art_scan_ocr_lens", size: 78)
                    }
                }

                VStack(alignment: .leading, spacing: 14) {
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        HStack {
                            YuckIconView(icon: .photoLibrary, size: 19, color: .white)
                            Text("Choose Label Photo from Library")
                                .font(YuckTypography.ctaLabel)
                            Spacer()
                            YuckIconView(icon: .arrowRight, size: 17, color: .white)
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .frame(minHeight: 54)
                        .background(EmeraldPalette.deepForest)
                        .clipShape(Capsule())
                    }

                    Text("OR PASTE INGREDIENT LIST DIRECTLY")
                        .editorialEyebrow(theme.subtleInk)
                        .padding(.top, 8)

                    TextEditor(text: $manualQuery)
                        .font(YuckTypography.prose)
                        .frame(minHeight: 130)
                        .padding(10)
                        .background(theme.softBand)
                        .overlay(alignment: .bottom) { HairlineRule() }

                    EditorialPrimaryButton(title: "Analyze Ingredients Text", isDisabled: manualQuery.trimmingCharacters(in: .whitespacesAndNewlines).count < 6) {
                        Task {
                            await appState.scanLabelOCR(manualQuery, modelContext: modelContext, existingRecords: scans)
                        }
                    }

                    if let err = appState.scanErrorMessage {
                        Text(err)
                            .font(YuckTypography.proseSmall)
                            .foregroundStyle(theme.badInk)
                    }
                }
                .padding(.horizontal, 22)
            }
        }
    }

    private func submitManual() {
        let q = manualQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return }
        Task {
            await appState.scanProductName(q, modelContext: modelContext, existingRecords: scans)
        }
    }

    private func handlePickedPhoto(_ item: PhotosPickerItem) async {
        isProcessingOCR = true
        defer { isProcessingOCR = false }
        if let data = try? await item.loadTransferable(type: Data.self),
           let uiImage = UIImage(data: data) {
            let text = await LabelOCRProcessor.extractText(from: uiImage)
            if text.isEmpty {
                appState.scanErrorMessage = "No readable ingredient text found in that photo."
            } else {
                await appState.scanLabelOCR(text, modelContext: modelContext, existingRecords: scans)
            }
        }
    }
}
