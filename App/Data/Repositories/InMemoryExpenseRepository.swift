import Foundation

@MainActor
final class InMemoryExpenseRepository: ExpenseRepository {
    private var expenses: [Expense]

    init(expenses: [Expense] = .samples) {
        self.expenses = expenses
    }

    func fetchExpenses() async throws -> [Expense] {
        expenses.sorted { $0.purchasedAt > $1.purchasedAt }
    }

    func save(_ expense: Expense) async throws {
        if let index = expenses.firstIndex(where: { $0.id == expense.id }) {
            expenses[index] = expense
        } else {
            expenses.append(expense)
        }
    }

    func delete(id: UUID) async throws {
        expenses.removeAll { $0.id == id }
    }
}

extension Array where Element == Expense {
    static var samples: [Expense] {
        let calendar = Calendar.current
        let now = Date()
        return [
            Expense(
                merchantName: "Shibuya Market",
                amountMinor: 4_280,
                category: .food,
                purchasedAt: now,
                syncState: .synced,
                serverVersion: 1
            ),
            Expense(
                merchantName: "Tokyo Metro",
                amountMinor: 980,
                category: .transport,
                purchasedAt: calendar.date(byAdding: .day, value: -1, to: now)!,
                syncState: .synced,
                serverVersion: 1
            ),
            Expense(
                merchantName: "Muji",
                amountMinor: 2_750,
                category: .shopping,
                purchasedAt: calendar.date(byAdding: .day, value: -2, to: now)!,
                syncState: .synced,
                serverVersion: 1
            ),
        ]
    }
}
