import Foundation

struct SyncSummary: Equatable {
    let pushedCount: Int
    let conflictCount: Int
    let pulledCount: Int
}

@MainActor
final class SyncEngine {
    private let store: SwiftDataSyncStore
    private let apiClient: SyncAPIClient

    init(store: SwiftDataSyncStore, apiClient: SyncAPIClient) {
        self.store = store
        self.apiClient = apiClient
    }

    func synchronize() async throws -> SyncSummary {
        let queued = try store.pendingMutations()
        var conflicts = 0

        if !queued.isEmpty {
            // A request key is stable for this exact batch. Retrying after an
            // ambiguous timeout cannot create the same expense twice.
            let key = "sync-\(queued[0].id.uuidString)-\(queued.count)"
            let response = try await apiClient.push(
                mutations: queued.map(\.dto),
                idempotencyKey: key
            )
            try store.apply(response)
            conflicts = response.conflicts.count
        }

        var cursor: String?
        var pulled = 0
        repeat {
            let page = try await apiClient.fetchExpenses(cursor: cursor)
            try store.mergeRemote(page.items)
            pulled += page.items.count
            cursor = page.nextCursor
        } while cursor != nil

        return SyncSummary(
            pushedCount: queued.count - conflicts,
            conflictCount: conflicts,
            pulledCount: pulled
        )
    }
}
