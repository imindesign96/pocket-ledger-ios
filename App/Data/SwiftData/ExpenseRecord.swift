import Foundation
import SwiftData

@Model
final class ExpenseRecord {
    @Attribute(.unique) var id: UUID
    var merchantName: String
    var amountMinor: Int
    var currencyCode: String
    var categoryRawValue: String
    var purchasedAt: Date
    var note: String
    var syncStateRawValue: String
    var serverVersion: Int
    var updatedAt: Date

    init(expense: Expense) {
        id = expense.id
        merchantName = expense.merchantName
        amountMinor = expense.amountMinor
        currencyCode = expense.currencyCode
        categoryRawValue = expense.category.rawValue
        purchasedAt = expense.purchasedAt
        note = expense.note
        syncStateRawValue = expense.syncState.rawValue
        serverVersion = expense.serverVersion
        updatedAt = expense.updatedAt
    }

    func update(from expense: Expense) {
        merchantName = expense.merchantName
        amountMinor = expense.amountMinor
        currencyCode = expense.currencyCode
        categoryRawValue = expense.category.rawValue
        purchasedAt = expense.purchasedAt
        note = expense.note
        syncStateRawValue = expense.syncState.rawValue
        serverVersion = expense.serverVersion
        updatedAt = expense.updatedAt
    }

    func toDomain() -> Expense {
        Expense(
            id: id,
            merchantName: merchantName,
            amountMinor: amountMinor,
            currencyCode: currencyCode,
            category: ExpenseCategory(rawValue: categoryRawValue) ?? .other,
            purchasedAt: purchasedAt,
            note: note,
            syncState: ExpenseSyncState(rawValue: syncStateRawValue) ?? .failed,
            serverVersion: serverVersion,
            updatedAt: updatedAt
        )
    }
}

