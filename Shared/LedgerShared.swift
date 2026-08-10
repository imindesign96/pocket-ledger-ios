import ActivityKit
import Foundation

enum LedgerSharedConstants {
    static let appGroup = "group.com.imindesign96.PocketLedger.shared"
    static let snapshotKey = "widget.ledgerSnapshot"
    static let quickExpenseKey = "intent.quickExpense"
}

struct LedgerWidgetSnapshot: Codable, Equatable {
    let monthlyTotalMinor: Int
    let pendingCount: Int
    let latestMerchant: String?
    let updatedAt: Date

    static let empty = LedgerWidgetSnapshot(
        monthlyTotalMinor: 0,
        pendingCount: 0,
        latestMerchant: nil,
        updatedAt: .distantPast
    )
}

struct ShoppingSessionAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        let currentTotalMinor: Int
        let itemCount: Int
        let isComplete: Bool
    }

    let budgetMinor: Int
    let currencyCode: String
}

