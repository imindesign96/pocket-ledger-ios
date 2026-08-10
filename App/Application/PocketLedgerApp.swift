import SwiftData
import SwiftUI

@main
struct PocketLedgerApp: App {
    private let modelContainer: ModelContainer
    private let environment: AppEnvironment

    init() {
        do {
            let schema = Schema([
                ExpenseRecord.self,
                PendingMutationRecord.self,
                SyncConflictRecord.self,
            ])
            let configuration = ModelConfiguration(schema: schema)
            modelContainer = try ModelContainer(
                for: schema,
                configurations: [configuration]
            )
            environment = AppEnvironment.make(modelContext: modelContainer.mainContext)
        } catch {
            fatalError("Could not create PocketLedger store: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            AppRootView(environment: environment)
                .modelContainer(modelContainer)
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
                syncEngine: environment.syncEngine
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
                SettingsPlaceholderView()
            }
            .tabItem {
                Label("Settings", systemImage: "gearshape.fill")
            }
        }
    }
}

private struct SettingsPlaceholderView: View {
    var body: some View {
        ContentUnavailableView {
            Label("Settings", systemImage: "lock.shield")
        } description: {
            Text("Security, sync, export, and premium controls arrive in later checkpoints.")
        }
        .navigationTitle("Settings")
    }
}
