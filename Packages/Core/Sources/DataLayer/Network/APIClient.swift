import Foundation
import Domain

/// Client HTTP mỏng cho backend Tam Ngữ. Lỗi mạng được đổi sang DomainError.
public struct APIClient: Sendable {
    public var baseURL: URL
    public var session: URLSession
    public var token: @Sendable () -> String?

    public init(baseURL: URL,
         session: URLSession = .shared,
         token: @escaping @Sendable () -> String? = { TokenStore.shared.accessToken }) {
        self.baseURL = baseURL; self.session = session; self.token = token
    }

    public func get<T: Decodable>(_ path: String, query: [String: String] = [:], as type: T.Type = T.self) async throws -> T {
        var components = URLComponents(url: baseURL.appending(path: path), resolvingAgainstBaseURL: false)!
        if !query.isEmpty { components.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) } }
        return try await send(URLRequest(url: components.url!))
    }

    public func post<B: Encodable, T: Decodable>(_ path: String, body: B, as type: T.Type = T.self) async throws -> T {
        var req = URLRequest(url: baseURL.appending(path: path))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONEncoder().encode(body)
        return try await send(req)
    }

    private func send<T: Decodable>(_ request: URLRequest) async throws -> T {
        var req = request
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        if let t = token() { req.setValue("Bearer \(t)", forHTTPHeaderField: "Authorization") }

        let data: Data, resp: URLResponse
        do { (data, resp) = try await session.data(for: req) }
        catch let error as URLError where error.code == .notConnectedToInternet { throw DomainError.offline }

        guard let http = resp as? HTTPURLResponse else { throw DomainError.server(-1) }
        if http.statusCode == 401 { throw DomainError.unauthorized }
        guard (200..<300).contains(http.statusCode) else { throw DomainError.server(http.statusCode) }

        if data.isEmpty, let empty = EmptyDTO() as? T { return empty }
        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(T.self, from: data)
        } catch { throw DomainError.server(0) }
    }
}
