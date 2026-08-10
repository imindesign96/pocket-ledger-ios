import Foundation
import SwiftData

@Model
final class SyncConflictRecord {
    @Attribute(.unique) var id: UUID
    var expenseID: UUID
    var localPayload: Data?
    var serverPayload: Data?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        expenseID: UUID,
        localPayload: Data?,
        serverPayload: Data?,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.expenseID = expenseID
        self.localPayload = localPayload
        self.serverPayload = serverPayload
        self.createdAt = createdAt
    }
}

