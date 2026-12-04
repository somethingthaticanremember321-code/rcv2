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
            if appState.scannerMode == .barcode {
                Color(hex: 0x091612).ignoresSafeArea()
            } else {
                theme.canvas.ignoresSafeArea()
            }

            VStack(spacing: 0) {
                // Sleek Top Chrome
                HStack(spacing: 12) {
                    Button {
                        VisionBarcodeView.applyTorch(false)
                        dismiss()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(appState.scannerMode == .barcode ? Color.white.opacity(0.14) : theme.card)
                                .frame(width: 40, height: 40)
                            YuckIconView(
                                icon: .closeCross,
                                size: 16,
                                color: appState.scannerMode == .barcode ? .white : theme.ink
                            )
                        }
                    }
                    .buttonStyle(TactilePressStyle())

                    SlidingSegmentControl(
                        options: [
                            (.barcode, appState.t("scan_barcode")),
                            (.ocr, appState.t("scan_ocr")),
                            (.compare, appState.t("scan_compare")),
                        ],
                        selection: $bindable.scannerMode,
                        darkTrack: appState.scannerMode == .barcode
                    )

                    Button {
                        isTorchOn.toggle()
                        VisionBarcodeView.applyTorch(isTorchOn)
                    } label: {
                        ZStack {
                            Circle()
                                .fill(
                                    isTorchOn
                                        ? EmeraldPalette.vibrant
                                        : (appState.scannerMode == .barcode ? Color.white.opacity(0.14) : theme.card)
                                )
                                .frame(width: 40, height: 40)
                            YuckIconView(
                                icon: .torchBolt,
                                size: 17,
                                color: isTorchOn ? .white : (appState.scannerMode == .barcode ? .white : theme.subtleInk)
                            )
                        }
                    }
                    .buttonStyle(TactilePressStyle())
                    .accessibilityLabel("Toggle Torch")
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)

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
                    TypingDotsWave()
                    Text(isProcessingOCR ? "Reading label..." : "Checking ingredients...")
                        .font(YuckTypography.proseStrong)
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 28)
                .padding(.vertical, 22)
                .background(EmeraldPalette.deepForest.opacity(0.95))
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .shadow(color: .black.opacity(0.35), radius: 20)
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
        ZStack(alignment: .bottom) {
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
                    .ignoresSafeArea(edges: .bottom)
                } else {
                    VStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(
                                    RadialGradient(
                                        colors: [EmeraldPalette.mintWhisper.opacity(0.32), .clear],
                                        center: .center,
                                        startRadius: 10,
                                        endRadius: 86
                                    )
                                )
                                .frame(width: 170, height: 170)
                            FloatingSpotArt(name: "art_scan_barcode_beam", size: 126, breathing: true)
                        }
                        Text("Point your iPhone at any barcode")
                            .font(YuckTypography.subheadline)
                            .foregroundStyle(.white)
                        Text("You can also search by product name or barcode below.")
                            .font(YuckTypography.proseSmall)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.white.opacity(0.75))
                            .padding(.horizontal, 36)
                    }
                    .padding(.bottom, 120)
                }

                if VisionBarcodeView.isScannerSupported &&
                    AVCaptureDevice.authorizationStatus(for: .video) == .authorized {
                    PulsingScanReticle()
                        .padding(.bottom, 120)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Yuka-style Floating Rounded Bottom Dock & Quick Result Preview
            VStack(spacing: 12) {
                if let latest = scans.first {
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
                                size: 42
                            )
                            VStack(alignment: .leading, spacing: 2) {
                                Text(latest.productName)
                                    .font(YuckTypography.nunito(15, weight: .bold))
                                    .foregroundStyle(theme.ink)
                                    .lineLimit(2)
                                    .fixedSize(horizontal: false, vertical: true)
                                Text("Last scanned · Tap for breakdown")
                                    .font(YuckTypography.caption)
                                    .foregroundStyle(theme.subtleInk)
                            }
                            Spacer(minLength: 4)
                            YuckScoreBadge(score: latest.score, showLabel: false)
                        }
                        .padding(14)
                        .background(theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .shadow(color: .black.opacity(0.22), radius: 14, y: 6)
                    }
                    .buttonStyle(TactilePressStyle())
                }

                HStack(spacing: 10) {
                    YuckIconView(icon: .searchLens, size: 16, color: theme.subtleInk)
                    TextField("Search product or barcode...", text: $manualQuery)
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.ink)
                        .submitLabel(.search)
                        .onSubmit { submitManual() }

                    Button(action: submitManual) {
                        Text("Check")
                            .font(YuckTypography.caption)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(EmeraldPalette.deepForest)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(TactilePressStyle())
                }
                .padding(.horizontal, 16)
                .frame(height: 52)
                .background(theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .shadow(color: .black.opacity(0.20), radius: 14, y: 6)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 18)
        }
    }

    private var ocrModeBody: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                YuckCard(padding: 18) {
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Read any ingredient label")
                                .font(YuckTypography.sectionHeadline)
                                .foregroundStyle(theme.ink)
                            Text("Snap or upload a photo of the back ingredient list when there's no barcode.")
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(theme.subtleInk)
                        }
                        FloatingSpotArt(name: "art_scan_ocr_lens", size: 74)
                    }
                }

                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    HStack(spacing: 10) {
                        YuckIconView(icon: .photoLibrary, size: 19, color: .white)
                        Text("Choose Label Photo")
                            .font(YuckTypography.ctaLabel)
                        Spacer()
                        YuckIconView(icon: .arrowRight, size: 17, color: .white)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .frame(minHeight: 54)
                    .background(EmeraldPalette.deepForest)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .shadow(color: EmeraldPalette.deepForest.opacity(0.22), radius: 12, y: 6)
                }

                YuckCard(padding: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Or paste an ingredient list")
                            .font(YuckTypography.subheadline)
                            .foregroundStyle(theme.ink)

                        TextEditor(text: $manualQuery)
                            .font(YuckTypography.prose)
                            .frame(minHeight: 130)
                            .padding(10)
                            .background(theme.softBand)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                        YuckPrimaryButton(
                            title: "Check These Ingredients",
                            isDisabled: manualQuery.trimmingCharacters(in: .whitespacesAndNewlines).count < 6
                        ) {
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
                }
            }
            .padding(20)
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
