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

    var body: some View {
        NavigationStack {
            Form {
                Section("Expense") {
                    TextField("Merchant", text: $merchantName)
                        .textInputAutocapitalization(.words)
                    TextField("Amount (JPY)", text: $amount)
                        .keyboardType(.numberPad)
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
}

