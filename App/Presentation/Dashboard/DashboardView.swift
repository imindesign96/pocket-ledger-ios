import Charts
import SwiftUI

struct DashboardView: View {
    @ObservedObject var viewModel: DashboardViewModel
    @State private var showsEditor = false
    @State private var showsScanner = false
    @State private var scannedDraft: ReceiptDraft?
    @State private var scanError: String?
    @State private var isProcessingReceipt = false

    private let scanPipeline = ReceiptScanPipeline()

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
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    Task { await viewModel.synchronize() }
                } label: {
                    Label("Sync", systemImage: "arrow.triangle.2.circlepath")
                }
                .disabled(viewModel.isSyncing)
                .accessibilityIdentifier("sync.button")

                Button {
                    showsScanner = true
                } label: {
                    Label("Scan receipt", systemImage: "doc.viewfinder")
                }
                .accessibilityIdentifier("receipt.scan.button")

                Button {
                    showsEditor = true
                } label: {
                    Label("Add manually", systemImage: "plus")
                }
                .accessibilityIdentifier("expense.add.button")
            }
        }
        .sheet(isPresented: $showsEditor) {
            ExpenseEditorView { expense in
                await viewModel.save(expense)
            }
        }
        .sheet(isPresented: $showsScanner) {
            ReceiptCaptureFlowView(
                onImages: processReceipt,
                onDemo: useDemoReceipt,
                onCancel: { showsScanner = false },
                onFailure: { error in
                    scanError = error.localizedDescription
                    showsScanner = false
                }
            )
        }
        .sheet(item: $scannedDraft) { draft in
            ExpenseEditorView(draft: draft) { expense in
                await viewModel.save(expense)
            }
        }
        .overlay {
            if isProcessingReceipt {
                ProgressView("Reading receipt…")
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
            }
        }
        .alert("Receipt scan failed", isPresented: Binding(
            get: { scanError != nil },
            set: { if !$0 { scanError = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(scanError ?? "Unknown error")
        }
    }

    private var content: some View {
        List {
            Section {
                summaryCard
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            Section {
                Label(
                    viewModel.syncMessage,
                    systemImage: viewModel.conflictCount > 0
                        ? "exclamationmark.triangle.fill"
                        : "icloud"
                )
                .foregroundStyle(viewModel.conflictCount > 0 ? .orange : .secondary)
            }

            Section("By category") {
                Chart(viewModel.categorySpending) { item in
                    BarMark(
                        x: .value("Amount", item.amountMinor),
                        y: .value("Category", item.category.title)
                    )
                    .foregroundStyle(.indigo.gradient)
                    .annotation(position: .trailing) {
                        Text(CurrencyFormatter.string(
                            amountMinor: item.amountMinor,
                            currencyCode: "JPY"
                        ))
                        .font(.caption2)
                    }
                }
                .frame(height: 180)
                .accessibilityIdentifier("category.chart")
            }

            Section("Recent expenses") {
                ForEach(viewModel.expenses) { expense in
                    ExpenseRow(expense: expense)
                }
            }
        }
        .listStyle(.insetGrouped)
        .refreshable { await viewModel.synchronize() }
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

    private func processReceipt(_ images: [UIImage]) {
        showsScanner = false
        isProcessingReceipt = true
        Task {
            do {
                scannedDraft = try await scanPipeline.process(images: images)
            } catch {
                scanError = error.localizedDescription
            }
            isProcessingReceipt = false
        }
    }

    private func useDemoReceipt() {
        showsScanner = false
        scannedDraft = ReceiptParser().parse(lines: [
            RecognizedTextLine(text: "SHIBUYA MARKET", confidence: 0.98),
            RecognizedTextLine(text: "2026/08/11 18:42", confidence: 0.94),
            RecognizedTextLine(text: "Coffee 620", confidence: 0.91),
            RecognizedTextLine(text: "Sandwich 780", confidence: 0.90),
            RecognizedTextLine(text: "合計 ¥1,400", confidence: 0.99),
        ])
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
