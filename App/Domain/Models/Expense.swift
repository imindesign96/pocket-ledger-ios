import Foundation

enum ExpenseCategory: String, Codable, CaseIterable, Sendable {
    case food
    case transport
    case shopping
    case utilities
    case health
    case other

    var title: String {
        switch self {
        case .food: "Food"
        case .transport: "Transport"
        case .shopping: "Shopping"
        case .utilities: "Utilities"
        case .health: "Health"
        case .other: "Other"
        }
    }

    var systemImage: String {
        switch self {
        case .food: "fork.knife"
        case .transport: "train.side.front.car"
        case .shopping: "bag.fill"
        case .utilities: "bolt.fill"
        case .health: "cross.case.fill"
        case .other: "ellipsis.circle.fill"
        }
    }
}

enum ExpenseSyncState: String, Codable, Sendable {
    case pending
    case synced
    case failed
    case conflict
}

struct Expense: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    var merchantName: String
    var amountMinor: Int
    var currencyCode: String
    var category: ExpenseCategory
    var purchasedAt: Date
    var note: String
    var syncState: ExpenseSyncState
    var serverVersion: Int
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        merchantName: String,
        amountMinor: Int,
        currencyCode: String = "JPY",
        category: ExpenseCategory,
        purchasedAt: Date = Date(),
        note: String = "",
        syncState: ExpenseSyncState = .pending,
        serverVersion: Int = 0,
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.merchantName = merchantName
        self.amountMinor = amountMinor
        self.currencyCode = currencyCode
        self.category = category
        self.purchasedAt = purchasedAt
        self.note = note
        self.syncState = syncState
        self.serverVersion = serverVersion
        self.updatedAt = updatedAt
    }
}

