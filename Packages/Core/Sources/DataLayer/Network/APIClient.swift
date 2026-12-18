import Foundation
import Domain

/// Nơi giữ token đăng nhập của người học
public protocol TokenStorage: AnyObject, Sendable {
    var accessToken: String? { get }
    func save(_ token: String)
    func clear()
}

/// Lưu trong bộ nhớ — dùng cho test
public final class InMemoryTokenStore: TokenStorage, @unchecked Sendable {
    private let lock = NSLock()
    private var token: String?
    public init(_ token: String? = nil) { self.token = token }
    public var accessToken: String? { lock.withLock { token } }
    public func save(_ token: String) { lock.withLock { self.token = token } }
    public func clear() { lock.withLock { token = nil } }
}

/// Client HTTP cho backend Tam Ngữ (`/v1`). Đổi lỗi mạng / HTTP sang `DomainError` để tầng trên không phụ thuộc vào mạng.
public struct APIClient: Sendable {
    public let baseURL: URL
    public let tokens: TokenStorage
    let fetch: HTTPFetch

    public init(baseURL: URL, tokens: TokenStorage, fetch: @escaping HTTPFetch = HTTP.urlSession) {
        self.baseURL = baseURL; self.tokens = tokens; self.fetch = fetch
    }

    public var isSignedIn: Bool { tokens.accessToken != nil }

    public func get<T: Decodable>(_ path: String, query: [String: String] = [:], as type: T.Type = T.self) async throws -> T {
        try await send("GET", path, query: query, body: Optional<Empty>.none)
    }
    public func post<T: Decodable>(_ path: String, body: some Encodable, as type: T.Type = T.self) async throws -> T {
        try await send("POST", path, body: body)
    }
    public func put<T: Decodable>(_ path: String, body: some Encodable, as type: T.Type = T.self) async throws -> T {
        try await send("PUT", path, body: body)
    }
    public func patch<T: Decodable>(_ path: String, body: some Encodable, as type: T.Type = T.self) async throws -> T {
        try await send("PATCH", path, body: body)
    }
    public func delete(_ path: String, body: some Encodable) async throws {
        let _: Empty = try await send("DELETE", path, body: body)
    }

    /// Thân rỗng / kết quả rỗng
    public struct Empty: Codable, Sendable { public init() {} }

    private func send<T: Decodable, B: Encodable>(_ method: String, _ path: String, query: [String: String] = [:], body: B?) async throws -> T {
        var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)!
        if !query.isEmpty { components.queryItems = query.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) } }
        var req = URLRequest(url: components.url!, timeoutInterval: 30)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try Self.encoder.encode(body)
        }
        if let t = tokens.accessToken { req.setValue("Bearer \(t)", forHTTPHeaderField: "Authorization") }

        let data: Data, status: Int
        do { (data, status) = try await fetch(req) }
        catch let e as URLError where [.notConnectedToInternet, .networkConnectionLost, .timedOut, .cannotConnectToHost, .cannotFindHost, .dataNotAllowed].contains(e.code) {
            throw DomainError.offline
        }

        switch status {
        case 200..<300:
            if T.self == Empty.self || data.isEmpty, let empty = Empty() as? T { return empty }
            do { return try Self.decoder.decode(T.self, from: data) } catch { throw DomainError.server(0) }
        case 401:
            // Token hết hạn hoặc đã đổi mật khẩu ở máy khác
            if tokens.accessToken != nil, !path.hasPrefix("auth/") { tokens.clear() }
            throw Self.serverMessage(data).map(DomainError.message) ?? DomainError.unauthorized
        case 402: throw DomainError.aiLimitReached
        case 409:
            if path.hasPrefix("me/progress") { throw DomainError.conflict }
            throw Self.serverMessage(data).map(DomainError.message) ?? DomainError.conflict
        case 404: throw DomainError.notFound
        case 400, 403, 429, 503:
            throw Self.serverMessage(data).map(DomainError.message) ?? DomainError.server(status)
        default: throw DomainError.server(status)
        }
    }

    /// Lời nhắn tiếng Việt máy chủ gửi kèm lỗi (`{"message": "..."}` hoặc `{"message": ["...", ...]}`)
    static func serverMessage(_ data: Data) -> String? {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        if let m = obj["message"] as? String, !m.isEmpty { return m }
        if let list = obj["message"] as? [String], let first = list.first { return first }
        return nil
    }

    static let encoder: JSONEncoder = {
        let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; return e
    }()

    /// Ngày giờ máy chủ gửi dạng ISO 8601, có hoặc không có phần nghìn giây
    public static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .custom { decoder in
            let raw = try decoder.singleValueContainer().decode(String.self)
            if let date = ISO8601.parse(raw) { return date }
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Ngày không hợp lệ: \(raw)"))
        }
        return d
    }()
}

enum ISO8601 {
    static func parse(_ s: String) -> Date? {
        let a = ISO8601DateFormatter(); a.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = a.date(from: s) { return d }
        let b = ISO8601DateFormatter(); b.formatOptions = [.withInternetDateTime]
        return b.date(from: s)
    }
}
