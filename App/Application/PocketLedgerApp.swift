import SwiftData
import SwiftUI

@main
struct PocketLedgerApp: App {
    private let modelContainer: ModelContainer
    private let environment: AppEnvironment

    init() {
        do {
            let isUITesting = ProcessInfo.processInfo.arguments.contains("--ui-testing")
            let schema = Schema([
                ExpenseRecord.self,
                PendingMutationRecord.self,
                SyncConflictRecord.self,
            ])
            let configuration = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: isUITesting
            )
            modelContainer = try ModelContainer(
                for: schema,
                configurations: [configuration]
            )
            environment = AppEnvironment.make(
                modelContext: modelContainer.mainContext,
                isUITesting: isUITesting
            )
        } catch {
            fatalError("Could not create PocketLedger store: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ProtectedRootView(environment: environment)
                .modelContainer(modelContainer)
        }
    }
}

private struct ProtectedRootView: View {
    let environment: AppEnvironment

    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var lockController: AppLockController

    init(environment: AppEnvironment) {
        self.environment = environment
        _lockController = StateObject(wrappedValue: environment.appLockController)
    }

    var body: some View {
        Group {
            if lockController.isUnlocked {
                AppRootView(environment: environment)
            } else {
                AppLockedView(controller: lockController)
            }
        }
        .task { await lockController.unlockIfNeeded() }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .background {
                lockController.lockForBackground()
            } else if newPhase == .active {
                Task { await lockController.unlockIfNeeded() }
            }
        }
    }
}

private struct AppRootView: View {
    let environment: AppEnvironment

    @StateObject private var dashboardViewModel: DashboardViewModel

    init(environment: AppEnvironment) {
        self.environment = environment
        _dashboardViewModel = StateObject(
            wrappedValue: DashboardViewModel(
                repository: environment.expenseRepository,
                syncEngine: environment.syncEngine,
                snapshotStore: environment.snapshotStore
            )
        )
    }

    var body: some View {
        TabView {
            NavigationStack {
                DashboardView(viewModel: dashboardViewModel)
            }
            .tabItem {
                Label("Overview", systemImage: "chart.pie.fill")
            }

            NavigationStack {
                ShoppingSessionView(manager: environment.shoppingSessionManager)
            }
            .tabItem {
                Label("Shopping", systemImage: "cart.fill")
            }

            NavigationStack {
                SettingsView(
                    lockController: environment.appLockController,
                    premiumStore: environment.premiumStore
                )
            }
            .tabItem {
                Label("Settings", systemImage: "gearshape.fill")
            }
        }
        .task { await consumeQuickExpenseIfNeeded() }
    }

    private func consumeQuickExpenseIfNeeded() async {
        guard let quickExpense = QuickExpenseInbox.take() else { return }
        await dashboardViewModel.save(
            Expense(
                merchantName: quickExpense.merchantName,
                amountMinor: quickExpense.amountMinor,
                category: quickExpense.category
            )
        )
    }
}
