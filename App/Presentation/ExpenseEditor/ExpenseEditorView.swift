import SwiftUI

struct ExpenseEditorView: View {
    let onSave: (Expense) async -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var merchantName = ""
    @State private var amount = ""
    @State private var category = ExpenseCategory.food
    @State private var purchasedAt = Date()
    @State private var note = ""
    @State private var isSaving = false

    init(draft: ReceiptDraft? = nil, onSave: @escaping (Expense) async -> Void) {
        self.onSave = onSave
        _merchantName = State(initialValue: draft?.merchantName ?? "")
        _amount = State(initialValue: draft?.totalMinor.map(String.init) ?? "")
        _purchasedAt = State(initialValue: draft?.purchasedAt ?? Date())
        _note = State(initialValue: draft.map {
            "Scanned with \(Int($0.confidence * 100))% OCR confidence"
        } ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                if let confidence = scanConfidence {
                    Section {
                        Label(
                            "OCR confidence \(Int(confidence * 100))% — verify before saving",
                            systemImage: confidence >= 0.8 ? "checkmark.circle" : "exclamationmark.triangle"
                        )
                        .foregroundStyle(confidence >= 0.8 ? .green : .orange)
                    }
                }
                Section("Expense") {
                    TextField("Merchant", text: $merchantName)
                        .textInputAutocapitalization(.words)
                        .accessibilityIdentifier("expense.editor.merchant")
                    TextField("Amount (JPY)", text: $amount)
                        .keyboardType(.numberPad)
                        .accessibilityIdentifier("expense.editor.amount")
                    Picker("Category", selection: $category) {
                        ForEach(ExpenseCategory.allCases, id: \.self) { category in
                            Label(category.title, systemImage: category.systemImage)
                                .tag(category)
                        }
                    }
                    DatePicker("Purchased", selection: $purchasedAt)
                }

                Section("Note") {
                    TextField("Optional note", text: $note, axis: .vertical)
                }
            }
            .navigationTitle("New Expense")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: dismiss.callAsFunction)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            guard let amountMinor = Int(amount) else { return }
                            isSaving = true
                            await onSave(
                                Expense(
                                    merchantName: merchantName.trimmingCharacters(in: .whitespaces),
                                    amountMinor: amountMinor,
                                    category: category,
                                    purchasedAt: purchasedAt,
                                    note: note
                                )
                            )
                            dismiss()
                        }
                    }
                    .disabled(!canSave || isSaving)
                    .accessibilityIdentifier("expense.editor.save")
                }
            }
        }
    }

    private var canSave: Bool {
        !merchantName.trimmingCharacters(in: .whitespaces).isEmpty
            && (Int(amount) ?? 0) > 0
    }

    private var scanConfidence: Double? {
        guard note.hasPrefix("Scanned with ") else { return nil }
        let digits = note.filter(\.isNumber)
        return Double(digits).map { $0 / 100 }
    }
}
