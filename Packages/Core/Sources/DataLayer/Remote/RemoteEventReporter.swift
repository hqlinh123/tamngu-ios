import Foundation
import Domain

/// Gom sự kiện vào hàng đợi (lưu file để không mất khi tắt app) rồi gửi theo lô lên POST /v1/events.
/// Chỉ gửi mã thiết bị ngẫu nhiên do app tự tạo — không có tên, email hay nội dung người học gõ.
public actor RemoteEventReporter: EventReporter {
    struct Pending: Codable, Sendable { var name: String; var at: Date; var lessonId: String?; var props: [String: String]? }
    struct Batch: Encodable { var deviceId: String; var events: [Pending] }

    private let baseURL: URL
    private let queueURL: URL
    private let fetch: HTTPFetch
    private let deviceID: String
    private var queue: [Pending]?
    private var flushing = false
    static let maxQueue = 1000, batchSize = 200, autoFlushAt = 20

    public init(baseURL: URL, deviceID: String, queueURL: URL? = nil, fetch: @escaping HTTPFetch = HTTP.urlSession) {
        self.baseURL = baseURL; self.deviceID = deviceID; self.fetch = fetch
        self.queueURL = queueURL ?? FileProgressStore.defaultDirectory.appendingPathComponent("events-queue.json")
    }

    /// Mã thiết bị ẩn danh, tạo một lần rồi giữ trong UserDefaults
    public static func deviceID(defaults: UserDefaults = .standard) -> String {
        if let id = defaults.string(forKey: "tn.deviceId") { return id }
        let id = UUID().uuidString.lowercased()
        defaults.set(id, forKey: "tn.deviceId")
        return id
    }

    public func track(_ name: AppEvent, lessonID: String?, props: [String: String]) async {
        var q = load()
        q.append(Pending(name: name.rawValue, at: .now, lessonId: lessonID, props: props.isEmpty ? nil : props))
        if q.count > Self.maxQueue { q.removeFirst(q.count - Self.maxQueue) }
        save(q)
        if q.count >= Self.autoFlushAt { await flush() }
    }

    public var pendingCount: Int { load().count }

    /// Gửi các sự kiện đang chờ. Lỗi mạng thì giữ lại để gửi lần sau.
    public func flush() async {
        guard !flushing else { return }
        flushing = true; defer { flushing = false }
        while true {
            let q = load()
            guard !q.isEmpty else { return }
            let chunk = Array(q.prefix(Self.batchSize))
            var request = URLRequest(url: baseURL.appendingPathComponent("events"), timeoutInterval: 15)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            let encoder = JSONEncoder(); encoder.dateEncodingStrategy = .iso8601
            request.httpBody = try? encoder.encode(Batch(deviceId: deviceID, events: chunk))
            guard let (_, status) = try? await fetch(request) else { return }
            // 4xx: lô hỏng (sai định dạng) — bỏ đi để không kẹt mãi; 5xx: thử lại sau
            guard (200..<300).contains(status) || (400..<500).contains(status) && status != 429 else { return }
            save(Array(load().dropFirst(chunk.count)))
        }
    }

    private func load() -> [Pending] {
        if let queue { return queue }
        let decoder = JSONDecoder(); decoder.dateDecodingStrategy = .iso8601
        let value = (try? Data(contentsOf: queueURL)).flatMap { try? decoder.decode([Pending].self, from: $0) } ?? []
        queue = value
        return value
    }

    private func save(_ value: [Pending]) {
        queue = value
        let encoder = JSONEncoder(); encoder.dateEncodingStrategy = .iso8601
        try? FileManager.default.createDirectory(at: queueURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? encoder.encode(value).write(to: queueURL, options: .atomic)
    }
}
