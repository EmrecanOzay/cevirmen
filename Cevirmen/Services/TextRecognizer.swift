import UIKit
import Vision

/// Fotoğraftaki yazıyı cihaz üzerinde okur (Apple Vision).
enum TextRecognizer {
    enum RecognitionError: LocalizedError {
        case invalidImage
        var errorDescription: String? { "Fotoğraf okunamadı." }
    }

    static func recognize(in image: UIImage, language: AppLanguage) async throws -> String {
        guard let cgImage = image.cgImage else { throw RecognitionError.invalidImage }
        let orientation = CGImagePropertyOrientation(image.imageOrientation)

        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let request = VNRecognizeTextRequest()
                request.recognitionLevel = .accurate
                request.usesLanguageCorrection = true

                let supported = (try? request.supportedRecognitionLanguages()) ?? []
                if supported.contains(language.regionCode) {
                    request.recognitionLanguages = [language.regionCode]
                } else if let match = supported.first(where: { $0.hasPrefix(language.rawValue) }) {
                    request.recognitionLanguages = [match]
                } else {
                    // Türkçe gibi listede olmayan diller için otomatik algılama.
                    request.automaticallyDetectsLanguage = true
                }

                let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation, options: [:])
                do {
                    try handler.perform([request])
                    let observations = request.results ?? []
                    let lines = observations.compactMap { $0.topCandidates(1).first?.string }
                    continuation.resume(returning: lines.joined(separator: "\n"))
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
}

extension CGImagePropertyOrientation {
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up: self = .up
        case .upMirrored: self = .upMirrored
        case .down: self = .down
        case .downMirrored: self = .downMirrored
        case .left: self = .left
        case .leftMirrored: self = .leftMirrored
        case .right: self = .right
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}
