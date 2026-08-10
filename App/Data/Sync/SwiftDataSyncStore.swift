import Foundation
import SwiftData

struct QueuedMutation {
    let id: UUID
    let expenseID: UUID
    let kind: MutationKind
    let baseVersion: Int
    let expense: Expense?

    var dto: SyncMutationDTO {
        SyncMutationDTO(
            mutationID: id,
            expenseID: expenseID,
            kind: kind,
            baseVersion: baseVersion,
            payload: expense.map(ExpenseDTO.init)
        )
    }
}

@MainActor
final class SwiftDataSyncStore {
    private let modelContext: ModelContext
    private let domainDecoder = JSONDecoder()
    private let apiEncoder: JSONEncoder

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        apiEncoder = APIJSONCoding.makeEncoder()
    }

    func pendingMutations(limit: Int = 100) throws -> [QueuedMutation] {
        var descriptor = FetchDescriptor<PendingMutationRecord>()
        descriptor.sortBy = [SortDescriptor(\.createdAt)]
        descriptor.fetchLimit = limit
        return try modelContext.fetch(descriptor).map { record in
            QueuedMutation(
                id: record.id,
                expenseID: record.expenseID,
                kind: record.kind,
                baseVersion: record.baseVersion,
                expense: try record.payload.map {
                    try domainDecoder.decode(Expense.self, from: $0)
                }
            )
        }
    }

    func apply(_ response: SyncResponseDTO) throws {
        for accepted in response.accepted {
            if let expense = accepted.expense, expense.deletedAt == nil {
                try upsert(expense.toDomain())
            }
            if let mutation = try mutation(id: accepted.mutationID) {
                modelContext.delete(mutation)
            }
        }

        for conflict in response.conflicts {
            guard let mutation = try mutation(id: conflict.mutationID) else { continue }
            modelContext.insert(
                SyncConflictRecord(
                    expenseID: mutation.expenseID,
                    localPayload: conflict.local.flatMap { try? apiEncoder.encode($0) },
                    serverPayload: conflict.server.flatMap { try? apiEncoder.encode($0) }
                )
            )
            if let record = try expenseRecord(id: mutation.expenseID) {
                record.syncStateRawValue = ExpenseSyncState.conflict.rawValue
            }
            modelContext.delete(mutation)
        }
        try modelContext.save()
    }

    func mergeRemote(_ expenses: [ExpenseDTO]) throws {
        for dto in expenses where dto.deletedAt == nil {
            if let existing = try expenseRecord(id: dto.id) {
                let state = ExpenseSyncState(rawValue: existing.syncStateRawValue)
                guard state != .pending && state != .conflict else { continue }
                existing.update(from: dto.toDomain())
            } else {
                modelContext.insert(ExpenseRecord(expense: dto.toDomain()))
            }
        }
        try modelContext.save()
    }

    func conflictCount() throws -> Int {
        try modelContext.fetchCount(FetchDescriptor<SyncConflictRecord>())
    }

    private func upsert(_ expense: Expense) throws {
        if let record = try expenseRecord(id: expense.id) {
            record.update(from: expense)
        } else {
            modelContext.insert(ExpenseRecord(expense: expense))
        }
    }

    private func expenseRecord(id: UUID) throws -> ExpenseRecord? {
        let descriptor = FetchDescriptor<ExpenseRecord>(
            predicate: #Predicate { $0.id == id }
        )
        return try modelContext.fetch(descriptor).first
    }

    private func mutation(id: UUID) throws -> PendingMutationRecord? {
        let descriptor = FetchDescriptor<PendingMutationRecord>(
            predicate: #Predicate { $0.id == id }
        )
        return try modelContext.fetch(descriptor).first
    }
}
