import Foundation
import SwiftData

@MainActor
struct AppEnvironment {
    let expenseRepository: any ExpenseRepository
    let syncEngine: SyncEngine

    static func make(modelContext: ModelContext) -> AppEnvironment {
        let processInfo = ProcessInfo.processInfo
        let baseURLString = processInfo.environment["BACKEND_BASE_URL"]
            ?? "http://127.0.0.1:8090"
        let baseURL = URL(string: baseURLString)
            ?? URL(string: "http://127.0.0.1:8090")!

        return AppEnvironment(
            expenseRepository: SwiftDataExpenseRepository(modelContext: modelContext),
            syncEngine: SyncEngine(
                store: SwiftDataSyncStore(modelContext: modelContext),
                apiClient: SyncAPIClient(
                    baseURL: baseURL,
                    accessToken: processInfo.environment["ACCESS_TOKEN"]
                        ?? "demo-access-token"
                )
            )
        )
    }
}
