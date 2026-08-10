import Foundation

enum SyncAPIError: LocalizedError {
    case invalidResponse
    case unauthorized
    case server(statusCode: Int)

    var errorDescription: String? {
        switch self {
        case .invalidResponse: "The sync server returned an invalid response."
        case .unauthorized: "The PocketLedger session has expired."
        case .server(let statusCode): "Sync failed with HTTP \(statusCode)."
        }
    }
}

actor SyncAPIClient {
    private let baseURL: URL
    private let accessToken: String
    private let session: URLSession
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(
        baseURL: URL,
        accessToken: String,
        session: URLSession = .shared
    ) {
        self.baseURL = baseURL
        self.accessToken = accessToken
        self.session = session
        encoder = APIJSONCoding.makeEncoder()
        decoder = APIJSONCoding.makeDecoder()
    }

    func push(mutations: [SyncMutationDTO], idempotencyKey: String) async throws -> SyncResponseDTO {
        var request = authorizedRequest(path: "v1/sync")
        request.httpMethod = "POST"
        request.httpBody = try encoder.encode(SyncRequestDTO(mutations: mutations))
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(idempotencyKey, forHTTPHeaderField: "Idempotency-Key")
        return try await perform(request)
    }

    func fetchExpenses(cursor: String? = nil, limit: Int = 50) async throws -> ExpensePageDTO {
        var components = URLComponents(
            url: baseURL.appendingPathComponent("v1/expenses"),
            resolvingAgainstBaseURL: false
        )!
        components.queryItems = [
            URLQueryItem(name: "limit", value: String(limit)),
            cursor.map { URLQueryItem(name: "cursor", value: $0) },
        ].compactMap { $0 }
        var request = URLRequest(url: components.url!)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return try await perform(request)
    }

    private func authorizedRequest(path: String) -> URLRequest {
        var request = URLRequest(url: baseURL.appendingPathComponent(path))
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }

    private func perform<Response: Decodable>(_ request: URLRequest) async throws -> Response {
        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw SyncAPIError.invalidResponse
        }
        switch httpResponse.statusCode {
        case 200..<300:
            return try decoder.decode(Response.self, from: data)
        case 401:
            throw SyncAPIError.unauthorized
        default:
            throw SyncAPIError.server(statusCode: httpResponse.statusCode)
        }
    }
}
