import Foundation

struct ReceiptParser: Sendable {
    func parse(lines: [RecognizedTextLine]) -> ReceiptDraft {
        let cleanedLines = lines
            .map { RecognizedTextLine(text: $0.text.trimmingCharacters(in: .whitespacesAndNewlines), confidence: $0.confidence) }
            .filter { !$0.text.isEmpty }
        let rawText = cleanedLines.map(\.text).joined(separator: "\n")

        return ReceiptDraft(
            merchantName: merchant(from: cleanedLines),
            purchasedAt: purchaseDate(from: rawText),
            totalMinor: total(from: cleanedLines),
            items: [],
            confidence: confidence(from: cleanedLines),
            rawText: rawText
        )
    }

    private func merchant(from lines: [RecognizedTextLine]) -> String? {
        lines.first(where: { line in
            line.text.rangeOfCharacter(from: .letters) != nil
                && !containsTotalKeyword(line.text)
        })?.text
    }

    private func total(from lines: [RecognizedTextLine]) -> Int? {
        let preferred = lines.reversed().first { containsTotalKeyword($0.text) }
        if let preferred, let amount = lastAmount(in: preferred.text) {
            return amount
        }

        // Receipts usually place the payable amount near the bottom. Taking the
        // last amount is safer than the largest amount when tax subtotals exist.
        return lines.reversed().lazy.compactMap { lastAmount(in: $0.text) }.first
    }

    private func lastAmount(in text: String) -> Int? {
        let pattern = #"(?:¥|￥)?\s*([0-9]{1,3}(?:[,\s][0-9]{3})*|[0-9]+)(?:\.00)?"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        guard
            let match = regex.matches(in: text, range: range).last,
            let amountRange = Range(match.range(at: 1), in: text)
        else {
            return nil
        }
        let digits = text[amountRange].filter(\.isNumber)
        return Int(digits)
    }

    private func purchaseDate(from text: String) -> Date? {
        let pattern = #"(20[0-9]{2})[./年-]([01]?[0-9])[./月-]([0-3]?[0-9])"#
        guard
            let regex = try? NSRegularExpression(pattern: pattern),
            let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
            let yearRange = Range(match.range(at: 1), in: text),
            let monthRange = Range(match.range(at: 2), in: text),
            let dayRange = Range(match.range(at: 3), in: text)
        else {
            return nil
        }

        return Calendar(identifier: .gregorian).date(from: DateComponents(
            year: Int(text[yearRange]),
            month: Int(text[monthRange]),
            day: Int(text[dayRange])
        ))
    }

    private func confidence(from lines: [RecognizedTextLine]) -> Double {
        guard !lines.isEmpty else { return 0 }
        return lines.reduce(0) { $0 + $1.confidence } / Double(lines.count)
    }

    private func containsTotalKeyword(_ text: String) -> Bool {
        let normalized = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        return ["total", "合計", "お会計", "tong", "thanh toan"].contains { normalized.contains($0) }
    }
}

