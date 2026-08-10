import Foundation

struct LoadExpensesUseCase {
    let repository: any ExpenseRepository

    @MainActor
    func callAsFunction() async throws -> [Expense] {
        try await repository.fetchExpenses()
    }
}

struct SaveExpenseUseCase {
    let repository: any ExpenseRepository

    @MainActor
    func callAsFunction(_ expense: Expense) async throws {
        try await repository.save(expense)
    }
}

