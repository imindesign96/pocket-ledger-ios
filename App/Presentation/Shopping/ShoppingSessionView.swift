import SwiftUI

struct ShoppingSessionView: View {
    @ObservedObject var manager: ShoppingSessionManager

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "cart.fill")
                .font(.system(size: 56))
                .foregroundStyle(.indigo)
            Text("Shopping Session")
                .font(.largeTitle.bold())
            Text(manager.currentTotalMinor, format: .currency(code: "JPY"))
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .accessibilityIdentifier("shopping.total")
            ProgressView(
                value: Double(manager.currentTotalMinor),
                total: Double(manager.budgetMinor)
            )
            .tint(manager.currentTotalMinor > manager.budgetMinor ? .red : .indigo)

            if manager.isActive {
                HStack {
                    Button("+ ¥500") { Task { await manager.add(amountMinor: 500) } }
                        .accessibilityIdentifier("shopping.add.500")
                    Button("+ ¥1,000") { Task { await manager.add(amountMinor: 1_000) } }
                }
                .buttonStyle(.bordered)
                Button("Finish Shopping") { Task { await manager.end() } }
                    .buttonStyle(.borderedProminent)
            } else {
                Button("Start Live Activity") { Task { await manager.start() } }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("shopping.start.button")
            }

            if let error = manager.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
        }
        .padding()
        .navigationTitle("Shopping")
    }
}
