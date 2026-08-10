import Foundation

enum APIJSONCoding {
    static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let value = try decoder.singleValueContainer().decode(String.self)
            let fractional = ISO8601DateFormatter()
            fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = fractional.date(from: value)
                ?? ISO8601DateFormatter().date(from: value) {
                return date
            }
            throw DecodingError.dataCorruptedError(
                in: try decoder.singleValueContainer(),
                debugDescription: "Invalid ISO-8601 date: \(value)"
            )
        }
        return decoder
    }
}

struct ExpenseDTO: Codable, Equatable {
    let id: UUID
    let merchantName: String
    let amountMinor: Int
    let currencyCode: String
    let category: ExpenseCategory
    let purchasedAt: Date
    let note: String
    let version: Int
    let updatedAt: Date
    let deletedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case category
        case note
        case version
        case merchantName = "merchant_name"
        case amountMinor = "amount_minor"
        case currencyCode = "currency_code"
        case purchasedAt = "purchased_at"
        case updatedAt = "updated_at"
        case deletedAt = "deleted_at"
    }

    init(expense: Expense) {
        id = expense.id
        merchantName = expense.merchantName
        amountMinor = expense.amountMinor
        currencyCode = expense.currencyCode
        category = expense.category
        purchasedAt = expense.purchasedAt
        note = expense.note
        version = expense.serverVersion
        updatedAt = expense.updatedAt
        deletedAt = nil
    }

    func toDomain(syncState: ExpenseSyncState = .synced) -> Expense {
        Expense(
            id: id,
            merchantName: merchantName,
            amountMinor: amountMinor,
            currencyCode: currencyCode,
            category: category,
            purchasedAt: purchasedAt,
            note: note,
            syncState: syncState,
            serverVersion: version,
            updatedAt: updatedAt
        )
    }
}

struct ExpensePageDTO: Decodable {
    let items: [ExpenseDTO]
    let nextCursor: String?

    enum CodingKeys: String, CodingKey {
        case items
        case nextCursor = "next_cursor"
    }
}

struct SyncMutationDTO: Encodable {
    let mutationID: UUID
    let expenseID: UUID
    let kind: MutationKind
    let baseVersion: Int
    let payload: ExpenseDTO?

    enum CodingKeys: String, CodingKey {
        case kind
        case payload
        case mutationID = "mutation_id"
        case expenseID = "expense_id"
        case baseVersion = "base_version"
    }
}

struct SyncRequestDTO: Encodable {
    let mutations: [SyncMutationDTO]
}

struct AcceptedMutationDTO: Decodable {
    let mutationID: UUID
    let expense: ExpenseDTO?

    enum CodingKeys: String, CodingKey {
        case expense
        case mutationID = "mutation_id"
    }
}

struct SyncConflictDTO: Decodable {
    let mutationID: UUID
    let local: ExpenseDTO?
    let server: ExpenseDTO?

    enum CodingKeys: String, CodingKey {
        case local
        case server
        case mutationID = "mutation_id"
    }
}

struct SyncResponseDTO: Decodable {
    let accepted: [AcceptedMutationDTO]
    let conflicts: [SyncConflictDTO]
    let serverTime: Date

    enum CodingKeys: String, CodingKey {
        case accepted
        case conflicts
        case serverTime = "server_time"
    }
}
