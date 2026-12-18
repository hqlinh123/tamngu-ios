import Foundation
import Domain

/// Lưu tiến độ thành file JSON trong Application Support. Ghi nguyên tử để không hỏng file khi app bị tắt giữa chừng.
public actor FileProgressStore: ProgressStore {
    private let url: URL
    private var cache: LearnerProgress?

    /// Thư mục dữ liệu của app: Application Support/TamNgu
    public static var defaultDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appending(path: "TamNgu", directoryHint: .isDirectory)
    }

    public init(url: URL? = nil) {
        self.url = url ?? Self.defaultDirectory.appending(path: "progress.json")
    }

    public func load() async -> LearnerProgress {
        if let cache { return cache }
        let value = (try? Data(contentsOf: url)).flatMap { try? Self.decoder.decode(LearnerProgress.self, from: $0) } ?? LearnerProgress()
        cache = value
        return value
    }

    @discardableResult
    public func update<T: Sendable>(_ change: @Sendable (inout LearnerProgress) -> T) async throws -> T {
        var value = await load()
        let result = change(&value)
        try write(value)
        cache = value
        return result
    }

    private func write(_ value: LearnerProgress) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let data = try Self.encoder.encode(value)
        try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    private static let encoder: JSONEncoder = {
        let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; e.outputFormatting = [.sortedKeys]; return e
    }()
    private static let decoder: JSONDecoder = {
        let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d
    }()
}
