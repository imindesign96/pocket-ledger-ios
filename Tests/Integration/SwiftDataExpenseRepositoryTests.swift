import SwiftData
import XCTest
@testable import PocketLedger

@MainActor
final class SwiftDataExpenseRepositoryTests: XCTestCase {
    func testSavingPersistsExpenseAndQueuesMutation() async throws {
        let container = try makeContainer()
        let repository = SwiftDataExpenseRepository(
            modelContext: container.mainContext,
            seedsOnEmpty: false
        )
        let expense = Expense(
            merchantName: "Offline Cafe",
            amountMinor: 750,
            category: .food
        )

        try await repository.save(expense)
        let loaded = try await repository.fetchExpenses()

        XCTAssertEqual(loaded.count, 1)
        XCTAssertEqual(loaded.first?.merchantName, "Offline Cafe")
        XCTAssertEqual(loaded.first?.syncState, .pending)
        XCTAssertEqual(try repository.pendingMutationCount(), 1)
    }

    func testDeletingRemovesLocalRecordAndQueuesTombstone() async throws {
        let container = try makeContainer()
        let repository = SwiftDataExpenseRepository(
            modelContext: container.mainContext,
            seedsOnEmpty: false
        )
        let expense = Expense(merchantName: "Delete Me", amountMinor: 300, category: .other)
        try await repository.save(expense)

        try await repository.delete(id: expense.id)

        let remainingExpenses = try await repository.fetchExpenses()
        XCTAssertTrue(remainingExpenses.isEmpty)
        XCTAssertEqual(try repository.pendingMutationCount(), 1)
    }

    private func makeContainer() throws -> ModelContainer {
        let schema = Schema([ExpenseRecord.self, PendingMutationRecord.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [configuration])
    }
}
