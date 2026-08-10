import Foundation

@MainActor
struct AppEnvironment {
    let expenseRepository: any ExpenseRepository

    static func make() -> AppEnvironment {
        AppEnvironment(expenseRepository: InMemoryExpenseRepository())
    }
}

