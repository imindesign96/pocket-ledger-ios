import XCTest
@testable import PocketLedger

final class ExpenseDomainTests: XCTestCase {
    func testMonthlyTotalUsesIntegerMinorUnits() async throws {
        let repository = await InMemoryExpenseRepository(expenses: [
            Expense(merchantName: "A", amountMinor: 1_250, category: .food),
            Expense(merchantName: "B", amountMinor: 2_750, category: .transport),
        ])
        let viewModel = await DashboardViewModel(repository: repository)

        await viewModel.load()

        let total = await viewModel.monthlyTotalMinor
        XCTAssertEqual(total, 4_000)
    }

    func testSavingAnExpenseUsesTheSameIdentifierForReplacement() async throws {
        let id = UUID()
        let repository = await InMemoryExpenseRepository(expenses: [
            Expense(id: id, merchantName: "Before", amountMinor: 500, category: .other),
        ])

        try await repository.save(
            Expense(id: id, merchantName: "After", amountMinor: 800, category: .shopping)
        )
        let expenses = try await repository.fetchExpenses()

        XCTAssertEqual(expenses.count, 1)
        XCTAssertEqual(expenses.first?.merchantName, "After")
        XCTAssertEqual(expenses.first?.amountMinor, 800)
    }
}

