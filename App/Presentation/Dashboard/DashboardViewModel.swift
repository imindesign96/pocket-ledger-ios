import Foundation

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

    private let loadExpenses: LoadExpensesUseCase
    private let saveExpense: SaveExpenseUseCase

    init(repository: any ExpenseRepository) {
        loadExpenses = LoadExpensesUseCase(repository: repository)
        saveExpense = SaveExpenseUseCase(repository: repository)
    }

    var monthlyTotalMinor: Int {
        expenses.reduce(0) { $0 + $1.amountMinor }
    }

    var pendingCount: Int {
        expenses.count { $0.syncState == .pending }
    }

    func load() async {
        guard state == .idle else { return }
        state = .loading
        do {
            expenses = try await loadExpenses()
            state = .loaded
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    func addPracticeExpense() async {
        let expense = Expense(
            merchantName: "Practice Coffee",
            amountMinor: 620,
            category: .food
        )
        do {
            try await saveExpense(expense)
            expenses = try await loadExpenses()
        } catch {
            state = .failed(error.localizedDescription)
        }
    }
}

