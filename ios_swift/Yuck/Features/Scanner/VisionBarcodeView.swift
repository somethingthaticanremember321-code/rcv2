import SwiftUI
import VisionKit
import AVFoundation

struct VisionBarcodeView: UIViewControllerRepresentable {
    let onDetectedBarcode: (String) -> Void
    @Binding var isTorchOn: Bool

    static var isScannerSupported: Bool {
        DataScannerViewController.isSupported && DataScannerViewController.isAvailable
    }

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let controller = DataScannerViewController(
            recognizedDataTypes: [.barcode()],
            qualityLevel: .accurate,
            recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: true,
            isPinchToZoomEnabled: true,
            isGuidanceEnabled: true,
            isHighlightingEnabled: true
        )
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: DataScannerViewController, context: Context) {
        if !uiViewController.isScanning && Self.isScannerSupported {
            try? uiViewController.startScanning()
        }
        if context.coordinator.lastTorchState != isTorchOn {
            context.coordinator.lastTorchState = isTorchOn
            Self.applyTorch(isTorchOn)
        }
    }

    static func dismantleUIViewController(_ uiViewController: DataScannerViewController, coordinator: Coordinator) {
        uiViewController.stopScanning()
        applyTorch(false)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onDetectedBarcode: onDetectedBarcode)
    }

    static func applyTorch(_ on: Bool) {
        guard let device = AVCaptureDevice.default(for: .video),
              device.hasTorch,
              device.isTorchAvailable else { return }
        do {
            try device.lockForConfiguration()
            if on {
                try device.setTorchModeOn(level: AVCaptureDevice.maxAvailableTorchLevel)
            } else {
                device.torchMode = .off
            }
            device.unlockForConfiguration()
        } catch {
            // Safe no-op when torch unavailable on device/simulator
        }
    }

    @MainActor
    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let onDetectedBarcode: (String) -> Void
        var lastTorchState: Bool = false
        private var lastDeliveredCode: String?
        private var lastDeliveryTime: Date = .distantPast

        init(onDetectedBarcode: @escaping (String) -> Void) {
            self.onDetectedBarcode = onDetectedBarcode
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            for item in addedItems {
                if case .barcode(let barcode) = item,
                   let payload = barcode.payloadStringValue?.trimmingCharacters(in: .whitespacesAndNewlines),
                   !payload.isEmpty {
                    let now = Date()
                    if payload != lastDeliveredCode || now.timeIntervalSince(lastDeliveryTime) > 2.5 {
                        lastDeliveredCode = payload
                        lastDeliveryTime = now
                        onDetectedBarcode(payload)
                    }
                    break
                }
            }
        }
    }
}
