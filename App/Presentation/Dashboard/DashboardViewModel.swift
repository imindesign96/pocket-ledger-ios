import Foundation

struct CategorySpending: Identifiable {
    let category: ExpenseCategory
    let amountMinor: Int
    var id: ExpenseCategory { category }
}

@MainActor
final class DashboardViewModel: ObservableObject {
    enum State: Equatable {
        case idle
        case loading
        case loaded
        case failed(String)
    }

    @Published private(set) var state: State = .idle
    @Published private(set) var expenses: [Expense] = []
    @Published private(set) var isSyncing = false
    @Published private(set) var syncMessage = "Stored locally"
    @Published private(set) var conflictCount = 0

    private let loadExpenses: LoadExpensesUseCase
    private let saveExpense: SaveExpenseUseCase
    private let syncEngine: SyncEngine?
    private let snapshotStore: LedgerSnapshotStore?

    init(
        repository: any ExpenseRepository,
        syncEngine: SyncEngine? = nil,
        snapshotStore: LedgerSnapshotStore? = nil
    ) {
        loadExpenses = LoadExpensesUseCase(repository: repository)
        saveExpense = SaveExpenseUseCase(repository: repository)
        self.syncEngine = syncEngine
        self.snapshotStore = snapshotStore
    }

    var monthlyTotalMinor: Int {
        expenses.reduce(0) { $0 + $1.amountMinor }
    }

    var pendingCount: Int {
        expenses.count { $0.syncState == .pending }
    }

    var categorySpending: [CategorySpending] {
        Dictionary(grouping: expenses, by: \.category)
            .map { category, expenses in
                CategorySpending(
                    category: category,
                    amountMinor: expenses.reduce(0) { $0 + $1.amountMinor }
                )
            }
            .sorted { $0.amountMinor > $1.amountMinor }
    }

    func load() async {
        guard state == .idle else { return }
        state = .loading
        do {
            expenses = try await loadExpenses()
            snapshotStore?.save(expenses: expenses)
            state = .loaded
            await synchronize()
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    func save(_ expense: Expense) async {
        do {
            try await saveExpense(expense)
            expenses = try await loadExpenses()
            snapshotStore?.save(expenses: expenses)
            await synchronize()
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    func synchronize() async {
        guard let syncEngine else { return }
        guard !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }

        do {
            let summary = try await syncEngine.synchronize()
            expenses = try await loadExpenses()
            snapshotStore?.save(expenses: expenses)
            conflictCount = summary.conflictCount
            syncMessage = summary.conflictCount > 0
                ? "\(summary.conflictCount) conflict needs review"
                : "Synced \(summary.pushedCount) change(s)"
        } catch {
            // Offline is a normal state. Local writes remain usable and queued.
            syncMessage = "Offline — changes stay queued"
        }
    }
}
