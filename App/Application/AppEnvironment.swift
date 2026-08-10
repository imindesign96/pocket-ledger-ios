import Foundation
import SwiftData

@MainActor
struct AppEnvironment {
    let expenseRepository: any ExpenseRepository
    let syncEngine: SyncEngine?
    let appLockController: AppLockController
    let premiumStore: PremiumStore
    let shoppingSessionManager: ShoppingSessionManager
    let snapshotStore: LedgerSnapshotStore

    static func make(modelContext: ModelContext, isUITesting: Bool) -> AppEnvironment {
        let processInfo = ProcessInfo.processInfo
        let baseURLString = processInfo.environment["BACKEND_BASE_URL"]
            ?? "http://127.0.0.1:8090"
        let baseURL = URL(string: baseURLString)
            ?? URL(string: "http://127.0.0.1:8090")!

        let keychain = KeychainStore(service: "com.imindesign96.PocketLedger.session")
        try? keychain.save(Data("demo-refresh-token".utf8), account: "refresh-token")

        let repository: any ExpenseRepository = isUITesting
            ? InMemoryExpenseRepository()
            : SwiftDataExpenseRepository(modelContext: modelContext)
        let syncEngine = isUITesting ? nil : SyncEngine(
                store: SwiftDataSyncStore(modelContext: modelContext),
                apiClient: SyncAPIClient(
                    baseURL: baseURL,
                    accessToken: processInfo.environment["ACCESS_TOKEN"]
                        ?? "demo-access-token"
                )
            )

        return AppEnvironment(
            expenseRepository: repository,
            syncEngine: syncEngine,
            appLockController: AppLockController(),
            premiumStore: PremiumStore(),
            shoppingSessionManager: ShoppingSessionManager(simulatesActivity: isUITesting),
            snapshotStore: LedgerSnapshotStore()
        )
    }
}
