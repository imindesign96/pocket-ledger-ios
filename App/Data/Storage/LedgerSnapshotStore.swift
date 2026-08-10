import Foundation
import WidgetKit

struct LedgerSnapshotStore {
    private let defaults: UserDefaults?
    private let encoder = JSONEncoder()

    init(defaults: UserDefaults? = UserDefaults(suiteName: LedgerSharedConstants.appGroup)) {
        self.defaults = defaults
    }

    func save(expenses: [Expense]) {
        let snapshot = LedgerWidgetSnapshot(
            monthlyTotalMinor: expenses.reduce(0) { $0 + $1.amountMinor },
            pendingCount: expenses.count { $0.syncState == .pending },
            latestMerchant: expenses.first?.merchantName,
            updatedAt: Date()
        )
        guard let data = try? encoder.encode(snapshot) else { return }
        defaults?.set(data, forKey: LedgerSharedConstants.snapshotKey)
        WidgetCenter.shared.reloadTimelines(ofKind: "PocketLedgerSummary")
    }
}

