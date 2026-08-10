import Foundation
import SwiftData

@MainActor
struct AppEnvironment {
    let expenseRepository: any ExpenseRepository

    static func make(modelContext: ModelContext) -> AppEnvironment {
        AppEnvironment(
            expenseRepository: SwiftDataExpenseRepository(modelContext: modelContext)
        )
    }
}
