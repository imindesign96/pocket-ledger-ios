import Foundation
import SwiftData

@MainActor
final class SwiftDataExpenseRepository: ExpenseRepository {
    private let modelContext: ModelContext
    private let encoder = JSONEncoder()

    init(modelContext: ModelContext, seedsOnEmpty: Bool = true) {
        self.modelContext = modelContext
        if seedsOnEmpty {
            seedIfNeeded()
        }
    }

    func fetchExpenses() async throws -> [Expense] {
        var descriptor = FetchDescriptor<ExpenseRecord>()
        descriptor.sortBy = [SortDescriptor(\.purchasedAt, order: .reverse)]
        return try modelContext.fetch(descriptor).map { $0.toDomain() }
    }

    func save(_ expense: Expense) async throws {
        var pendingExpense = expense
        pendingExpense.syncState = .pending
        pendingExpense.updatedAt = Date()

        if let record = try record(id: expense.id) {
            record.update(from: pendingExpense)
        } else {
            modelContext.insert(ExpenseRecord(expense: pendingExpense))
        }

        modelContext.insert(
            PendingMutationRecord(
                expenseID: expense.id,
                kind: .upsert,
                payload: try encoder.encode(pendingExpense)
            )
        )
        try modelContext.save()
    }

    func delete(id: UUID) async throws {
        if let record = try record(id: id) {
            modelContext.delete(record)
        }
        modelContext.insert(
            PendingMutationRecord(expenseID: id, kind: .delete, payload: nil)
        )
        try modelContext.save()
    }

    func pendingMutationCount() throws -> Int {
        try modelContext.fetchCount(FetchDescriptor<PendingMutationRecord>())
    }

    private func record(id: UUID) throws -> ExpenseRecord? {
        let descriptor = FetchDescriptor<ExpenseRecord>(
            predicate: #Predicate { $0.id == id }
        )
        return try modelContext.fetch(descriptor).first
    }

    private func seedIfNeeded() {
        let descriptor = FetchDescriptor<ExpenseRecord>()
        guard (try? modelContext.fetchCount(descriptor)) == 0 else { return }
        for expense in [Expense].samples {
            modelContext.insert(ExpenseRecord(expense: expense))
        }
        try? modelContext.save()
    }
}

