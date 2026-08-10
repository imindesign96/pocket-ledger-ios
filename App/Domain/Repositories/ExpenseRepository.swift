import Foundation

@MainActor
protocol ExpenseRepository: AnyObject {
    func fetchExpenses() async throws -> [Expense]
    func save(_ expense: Expense) async throws
    func delete(id: UUID) async throws
}

