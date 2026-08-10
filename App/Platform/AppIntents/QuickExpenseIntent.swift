import AppIntents
import Foundation

enum QuickExpenseCategory: String, AppEnum {
    case food
    case transport
    case shopping
    case other

    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Expense category")
    static let caseDisplayRepresentations: [QuickExpenseCategory: DisplayRepresentation] = [
        .food: "Food",
        .transport: "Transport",
        .shopping: "Shopping",
        .other: "Other",
    ]

    var domainCategory: ExpenseCategory {
        ExpenseCategory(rawValue: rawValue) ?? .other
    }
}

struct PendingQuickExpense: Codable {
    let merchantName: String
    let amountMinor: Int
    let category: ExpenseCategory
}

enum QuickExpenseInbox {
    static func store(_ expense: PendingQuickExpense) {
        let defaults = UserDefaults(suiteName: LedgerSharedConstants.appGroup)
        defaults?.set(try? JSONEncoder().encode(expense), forKey: LedgerSharedConstants.quickExpenseKey)
    }

    static func take() -> PendingQuickExpense? {
        let defaults = UserDefaults(suiteName: LedgerSharedConstants.appGroup)
        guard
            let data = defaults?.data(forKey: LedgerSharedConstants.quickExpenseKey),
            let expense = try? JSONDecoder().decode(PendingQuickExpense.self, from: data)
        else {
            return nil
        }
        defaults?.removeObject(forKey: LedgerSharedConstants.quickExpenseKey)
        return expense
    }
}

struct AddExpenseIntent: AppIntent {
    static let title: LocalizedStringResource = "Add Expense"
    static let description = IntentDescription("Create an expense draft in PocketLedger.")
    static let openAppWhenRun = true

    @Parameter(title: "Merchant") var merchant: String
    @Parameter(title: "Amount in yen") var amount: Int
    @Parameter(title: "Category") var category: QuickExpenseCategory

    static var parameterSummary: some ParameterSummary {
        Summary("Add \(\.$amount) yen at \(\.$merchant)") {
            \.$category
        }
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard amount > 0 else {
            return .result(dialog: "The amount must be greater than zero.")
        }
        QuickExpenseInbox.store(
            PendingQuickExpense(
                merchantName: merchant,
                amountMinor: amount,
                category: category.domainCategory
            )
        )
        return .result(dialog: "PocketLedger will add \(amount) yen at \(merchant).")
    }
}

struct PocketLedgerShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AddExpenseIntent(),
            phrases: ["Add an expense in \(.applicationName)"],
            shortTitle: "Add Expense",
            systemImageName: "plus.circle.fill"
        )
    }
}
