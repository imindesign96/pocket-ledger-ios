import Foundation

struct ReceiptItemDraft: Identifiable, Equatable, Sendable {
    let id: UUID
    let name: String
    let amountMinor: Int?

    init(id: UUID = UUID(), name: String, amountMinor: Int?) {
        self.id = id
        self.name = name
        self.amountMinor = amountMinor
    }
}

struct ReceiptDraft: Identifiable, Equatable, Sendable {
    let id: UUID
    let merchantName: String?
    let purchasedAt: Date?
    let totalMinor: Int?
    let currencyCode: String
    let items: [ReceiptItemDraft]
    let confidence: Double
    let rawText: String

    init(
        id: UUID = UUID(),
        merchantName: String?,
        purchasedAt: Date?,
        totalMinor: Int?,
        currencyCode: String = "JPY",
        items: [ReceiptItemDraft] = [],
        confidence: Double,
        rawText: String
    ) {
        self.id = id
        self.merchantName = merchantName
        self.purchasedAt = purchasedAt
        self.totalMinor = totalMinor
        self.currencyCode = currencyCode
        self.items = items
        self.confidence = confidence
        self.rawText = rawText
    }
}

struct RecognizedTextLine: Equatable, Sendable {
    let text: String
    let confidence: Double
}

