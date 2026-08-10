import Foundation
import SwiftData

enum MutationKind: String, Codable {
    case upsert
    case delete
}

@Model
final class PendingMutationRecord {
    @Attribute(.unique) var id: UUID
    var expenseID: UUID
    var kindRawValue: String
    var payload: Data?
    var createdAt: Date
    var attemptCount: Int

    init(
        id: UUID = UUID(),
        expenseID: UUID,
        kind: MutationKind,
        payload: Data?,
        createdAt: Date = Date(),
        attemptCount: Int = 0
    ) {
        self.id = id
        self.expenseID = expenseID
        kindRawValue = kind.rawValue
        self.payload = payload
        self.createdAt = createdAt
        self.attemptCount = attemptCount
    }

    var kind: MutationKind {
        MutationKind(rawValue: kindRawValue) ?? .upsert
    }
}

