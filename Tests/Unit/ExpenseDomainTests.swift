import XCTest
@testable import PocketLedger

final class ExpenseDomainTests: XCTestCase {
    func testAPIDecoderAcceptsNodeFractionalISODate() throws {
        let data = Data(#"""
        {
          "id":"11111111-1111-1111-1111-111111111111",
          "merchant_name":"Backend Grocery",
          "amount_minor":3280,
          "currency_code":"JPY",
          "category":"food",
          "purchased_at":"2026-08-11T10:00:00.123Z",
          "note":"",
          "version":1,
          "updated_at":"2026-08-11T10:00:00.456Z",
          "deleted_at":null
        }
        """#.utf8)

        let expense = try APIJSONCoding.makeDecoder().decode(ExpenseDTO.self, from: data)

        XCTAssertEqual(expense.amountMinor, 3_280)
        XCTAssertEqual(expense.version, 1)
    }

    func testReceiptParserPrefersLabelledTotalAndReadsJapaneseDate() throws {
        let draft = ReceiptParser().parse(lines: [
            RecognizedTextLine(text: "TOKYO STORE", confidence: 0.96),
            RecognizedTextLine(text: "2026年8月11日", confidence: 0.91),
            RecognizedTextLine(text: "小計 ¥1,200", confidence: 0.90),
            RecognizedTextLine(text: "合計 ¥1,320", confidence: 0.98),
        ])

        XCTAssertEqual(draft.merchantName, "TOKYO STORE")
        XCTAssertEqual(draft.totalMinor, 1_320)
        let components = Calendar(identifier: .gregorian).dateComponents(
            [.year, .month, .day],
            from: try XCTUnwrap(draft.purchasedAt)
        )
        XCTAssertEqual(components.year, 2026)
        XCTAssertEqual(components.month, 8)
        XCTAssertEqual(components.day, 11)
    }

    func testReceiptParserFallsBackToLastAmount() {
        let draft = ReceiptParser().parse(lines: [
            RecognizedTextLine(text: "CAFE", confidence: 0.9),
            RecognizedTextLine(text: "Coffee 500", confidence: 0.8),
            RecognizedTextLine(text: "550", confidence: 0.85),
        ])

        XCTAssertEqual(draft.totalMinor, 550)
    }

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
