import UIKit

struct ReceiptScanPipeline {
    private let recognizer: VisionReceiptRecognizer
    private let parser: ReceiptParser

    init(
        recognizer: VisionReceiptRecognizer = VisionReceiptRecognizer(),
        parser: ReceiptParser = ReceiptParser()
    ) {
        self.recognizer = recognizer
        self.parser = parser
    }

    func process(images: [UIImage]) async throws -> ReceiptDraft {
        let cgImages = try images.map { image in
            guard let cgImage = image.cgImage else {
                throw ReceiptRecognitionError.imageUnavailable
            }
            return cgImage
        }
        return parser.parse(lines: try await recognizer.recognize(cgImages: cgImages))
    }
}

