import Foundation
import Domain

/// Hàm gửi HTTP — tách ra để test không cần mạng. Trả về (dữ liệu, mã HTTP).
public typealias HTTPFetch = @Sendable (URLRequest) async throws -> (Data, Int)

public enum HTTP {
    /// URLSession thật; bản Debug ghi log request/response (xem `HTTPLog`)
    public static let urlSession: HTTPFetch = HTTPLog.wrap { request in
        let (data, response) = try await URLSession.shared.data(for: request)
        return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
    }
}

/// Nội dung khoá học do trang quản trị xuất bản (GET /v1/content/latest).
/// - Luôn trả ngay nội dung tốt nhất đang có trên máy: bản đã tải (nếu mới hơn) hoặc bản đóng gói trong app.
/// - `refresh()` hỏi máy chủ có bản mới không; có thì kiểm tra hợp lệ, lưu xuống đĩa và dùng từ lần đọc sau.
/// - Mất mạng hay máy chủ lỗi: app vẫn học bình thường bằng bản đang có.
public actor RemoteContentSource: ContentSource {
    private let baseURL: URL
    private let fallback: ContentSource
    private let cacheURL: URL
    private let fetch: HTTPFetch
    private var current: CourseContent?

    public init(baseURL: URL, fallback: ContentSource = BundledContentSource(),
                cacheURL: URL? = nil, fetch: @escaping HTTPFetch = HTTP.urlSession) {
        self.baseURL = baseURL; self.fallback = fallback; self.fetch = fetch
        self.cacheURL = cacheURL ?? FileProgressStore.defaultDirectory.appendingPathComponent("content-cache.json")
    }

    public func content() async throws -> CourseContent {
        if let current { return current }
        let bundled = try await fallback.content()
        if let data = try? Data(contentsOf: cacheURL),
           let cached = try? JSONDecoder().decode(CourseContent.self, from: data),
           cached.version > bundled.version, Self.isValid(cached) {
            current = cached
        } else {
            current = bundled
        }
        return current!
    }

    /// Tải bản mới nếu có. Trả về true khi nội dung đã đổi.
    @discardableResult
    public func refresh() async -> Bool {
        let have = (try? await content())?.version ?? 0
        var components = URLComponents(url: baseURL.appendingPathComponent("content/latest"), resolvingAgainstBaseURL: false)!
        components.queryItems = [URLQueryItem(name: "since", value: String(have))]
        var request = URLRequest(url: components.url!, timeoutInterval: 15)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        guard let (data, status) = try? await fetch(request), status == 200,
              let next = try? JSONDecoder().decode(CourseContent.self, from: data),
              next.version > have, Self.isValid(next) else { return false }
        try? FileManager.default.createDirectory(at: cacheURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: cacheURL, options: .atomic)
        current = next
        return true
    }

    /// Không nhận bản rỗng hoặc bài học trỏ tới từ không tồn tại — tránh làm hỏng app vì một lần xuất bản lỗi
    static func isValid(_ c: CourseContent) -> Bool {
        guard !c.entries.isEmpty, !c.units.isEmpty else { return false }
        let ids = Set(c.entries.map(\.word.id))
        return c.units.allSatisfy { unit in !unit.lessons.isEmpty && unit.lessons.allSatisfy { !$0.isEmpty && $0.allSatisfy(ids.contains) } }
    }
}
