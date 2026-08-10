import CoreGraphics
import Foundation
import Vision

enum ReceiptRecognitionError: LocalizedError {
    case imageUnavailable
    case recognitionFailed

    var errorDescription: String? {
        switch self {
        case .imageUnavailable: "The scanned receipt image could not be read."
        case .recognitionFailed: "Text recognition could not finish."
        }
    }
}

final class VisionReceiptRecognizer: @unchecked Sendable {
    func recognize(cgImages: [CGImage]) async throws -> [RecognizedTextLine] {
        var allLines: [RecognizedTextLine] = []
        for image in cgImages {
            allLines.append(contentsOf: try await recognize(cgImage: image))
        }
        return allLines
    }

    private func recognize(cgImage: CGImage) async throws -> [RecognizedTextLine] {
        try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if error != nil {
                    continuation.resume(throwing: ReceiptRecognitionError.recognitionFailed)
                    return
                }

                let observations = request.results as? [VNRecognizedTextObservation] ?? []
                let lines = observations.compactMap { observation -> RecognizedTextLine? in
                    guard let candidate = observation.topCandidates(1).first else { return nil }
                    return RecognizedTextLine(
                        text: candidate.string,
                        confidence: Double(candidate.confidence)
                    )
                }
                continuation.resume(returning: lines)
            }
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["ja-JP", "en-US", "vi-VN"]
            request.usesLanguageCorrection = true

            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try VNImageRequestHandler(cgImage: cgImage).perform([request])
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
}

