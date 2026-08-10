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

        try queueMutation(
            expenseID: expense.id,
            kind: .upsert,
            payload: encoder.encode(pendingExpense),
            baseVersion: expense.serverVersion
        )
        try modelContext.save()
    }

    func delete(id: UUID) async throws {
        let baseVersion = try record(id: id)?.serverVersion ?? 0
        if let record = try record(id: id) {
            modelContext.delete(record)
        }
        try queueMutation(
            expenseID: id,
            kind: .delete,
            payload: nil,
            baseVersion: baseVersion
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

    private func queueMutation(
        expenseID: UUID,
        kind: MutationKind,
        payload: Data?,
        baseVersion: Int
    ) throws {
        let descriptor = FetchDescriptor<PendingMutationRecord>(
            predicate: #Predicate { $0.expenseID == expenseID }
        )
        if let mutation = try modelContext.fetch(descriptor).first {
            mutation.kindRawValue = kind.rawValue
            mutation.payload = payload
            mutation.baseVersion = baseVersion
            mutation.createdAt = Date()
            mutation.attemptCount = 0
        } else {
            modelContext.insert(
                PendingMutationRecord(
                    expenseID: expenseID,
                    kind: kind,
                    payload: payload,
                    baseVersion: baseVersion
                )
            )
        }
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
