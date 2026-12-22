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
            request.recognitionLanguages = recognitionLanguages(supported: (try? request.supportedRecognitionLanguages()) ?? ["en-US"])
            request.automaticallyDetectsLanguage = true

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

    /// The phone's own languages first, then the other label languages we serve. Vision gives priority to
    /// the first ones, and a language this iOS version can't read is left out.
    static func recognitionLanguages(supported: [String], preferred: [String] = Locale.preferredLanguages) -> [String] {
        let wanted = preferred.map { String($0.prefix(2)) }
            + ["en", "tr", "ar", "es", "fr", "nl", "sv", "no", "nb", "da", "pl", "id", "uk", "ko", "ja"]
        var result: [String] = []
        for code in wanted {
            if let match = supported.first(where: { $0.hasPrefix(code + "-") || $0 == code }), !result.contains(match) {
                result.append(match)
            }
        }
        return result.isEmpty ? ["en-US"] : result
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
