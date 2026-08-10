import SwiftUI

struct DashboardView: View {
    @ObservedObject var viewModel: DashboardViewModel
    @State private var showsEditor = false

    var body: some View {
        Group {
            switch viewModel.state {
            case .idle, .loading:
                ProgressView("Loading ledger…")
            case .loaded:
                content
            case .failed(let message):
                ContentUnavailableView(
                    "Couldn’t load expenses",
                    systemImage: "exclamationmark.triangle",
                    description: Text(message)
                )
            }
        }
        .navigationTitle("PocketLedger")
        .task { await viewModel.load() }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showsEditor = true
                } label: {
                    Label("Add expense", systemImage: "plus")
                }
                .accessibilityIdentifier("expense.add.button")
            }
        }
        .sheet(isPresented: $showsEditor) {
            ExpenseEditorView { expense in
                await viewModel.save(expense)
            }
        }
    }

    private var content: some View {
        List {
            Section {
                summaryCard
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            Section("Recent expenses") {
                ForEach(viewModel.expenses) { expense in
                    ExpenseRow(expense: expense)
                }
            }
        }
        .listStyle(.insetGrouped)
        .accessibilityIdentifier("expense.list")
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Spent this month")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(CurrencyFormatter.string(
                amountMinor: viewModel.monthlyTotalMinor,
                currencyCode: "JPY"
            ))
            .font(.system(.largeTitle, design: .rounded, weight: .bold))

            Label(
                "\(viewModel.pendingCount) waiting to sync",
                systemImage: "arrow.triangle.2.circlepath"
            )
            .font(.caption)
            .foregroundStyle(viewModel.pendingCount == 0 ? .green : .orange)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(
            LinearGradient(
                colors: [.indigo.opacity(0.2), .cyan.opacity(0.12)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 22)
        )
    }
}

private struct ExpenseRow: View {
    let expense: Expense

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: expense.category.systemImage)
                .frame(width: 40, height: 40)
                .background(Color.indigo.opacity(0.12), in: Circle())
                .foregroundStyle(.indigo)

            VStack(alignment: .leading, spacing: 3) {
                Text(expense.merchantName)
                    .font(.headline)
                Text(expense.category.title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 3) {
                Text(CurrencyFormatter.string(
                    amountMinor: expense.amountMinor,
                    currencyCode: expense.currencyCode
                ))
                .fontWeight(.semibold)
                Image(systemName: expense.syncState == .synced ? "checkmark.icloud" : "icloud.and.arrow.up")
                    .font(.caption)
                    .foregroundStyle(expense.syncState == .synced ? .green : .orange)
                    .accessibilityLabel(expense.syncState.rawValue)
            }
        }
        .accessibilityIdentifier("expense.row.\(expense.id.uuidString)")
    }
}

enum CurrencyFormatter {
    static func string(amountMinor: Int, currencyCode: String) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currencyCode
        formatter.maximumFractionDigits = currencyCode == "JPY" ? 0 : 2
        let divisor = currencyCode == "JPY" ? Decimal(1) : Decimal(100)
        let amount = Decimal(amountMinor) / divisor
        return formatter.string(from: amount as NSDecimalNumber) ?? "—"
    }
}
