import Foundation
import UIKit
import ImageIO
import Vision

enum LabelOCRProcessor {
    static func extractText(from image: UIImage) async -> String {
        guard let cgImage = image.cgImage else { return "" }
        let orientation = cgImageOrientation(from: image.imageOrientation)
        return await Task.detached(priority: .userInitiated) {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["en-US", "es-ES", "tr-TR", "ar-SA"]

            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation, options: [:])
            do {
                try handler.perform([request])
                let observations = request.results ?? []
                return observations.compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
            } catch {
                return ""
            }
        }.value
    }

    private static func cgImageOrientation(from uiOrientation: UIImage.Orientation) -> CGImagePropertyOrientation {
        switch uiOrientation {
        case .up: return .up
        case .down: return .down
        case .left: return .left
        case .right: return .right
        case .upMirrored: return .upMirrored
        case .downMirrored: return .downMirrored
        case .leftMirrored: return .leftMirrored
        case .rightMirrored: return .rightMirrored
        @unknown default: return .up
        }
    }
}
