import Foundation
import Domain

/// Đồng bộ tiến độ học giữa máy và tài khoản (GET/PUT /v1/me/progress).
/// - Mỗi bản trên máy chủ có số phiên bản. Gửi lên kèm phiên bản đã biết; máy khác đã gửi trước thì nhận 409,
///   tải bản mới về, gộp (`LearnerProgress.merged`) rồi gửi lại — không mất bài học nào của máy nào.
/// - Chưa đăng nhập hoặc mất mạng: bỏ qua, lần sau đồng bộ tiếp.
public actor ProgressSync {
    private let api: APIClient
    private let store: ProgressStore
    private let defaults: UserDefaults
    private let debounce: Duration
    private var pending: Task<Void, Never>?
    private static let versionKey = "tn.progressVersion"

    public init(api: APIClient, store: ProgressStore, defaults: UserDefaults = .standard, debounce: Duration = .seconds(3)) {
        self.api = api; self.store = store; self.defaults = defaults; self.debounce = debounce
    }

    var version: Int {
        get { defaults.integer(forKey: Self.versionKey) }
        set { defaults.set(newValue, forKey: Self.versionKey) }
    }

    /// Gọi sau mỗi lần tiến độ thay đổi: gom nhiều thay đổi liên tiếp thành một lần gửi
    public func schedule() {
        guard api.isSignedIn else { return }
        pending?.cancel()
        let delay = debounce
        pending = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            try? await self?.syncNow()
        }
    }

    /// Tải bản trên máy chủ, gộp với bản trên máy, gửi bản gộp lên. Trả về thông tin tài khoản mới nhất.
    @discardableResult
    public func syncNow() async throws -> AccountDTO? {
        guard api.isSignedIn else { return nil }
        for _ in 0..<3 {
            let remote: ProgressEnvelope = try await api.get("me/progress")
            let local = await store.load()
            let merged = remote.progress.map { local.merged(with: $0) } ?? local
            if merged != local { try await store.update { $0 = merged } }
            do {
                let result: PutProgressResult = try await api.put("me/progress", body: PutProgressBody(baseVersion: remote.version, progress: merged))
                version = result.version
                try await store.update { result.user.apply(to: &$0) }
                return result.user
            } catch DomainError.conflict {
                continue // máy khác vừa gửi — tải lại và gộp tiếp
            }
        }
        throw DomainError.conflict
    }

    /// Đăng xuất: gửi nốt thay đổi rồi quên phiên bản
    public func reset() {
        pending?.cancel(); pending = nil
        version = 0
    }
}

/// Bọc ProgressStore: sau mỗi lần ghi thì hẹn đồng bộ lên tài khoản
public struct SyncingProgressStore: ProgressStore {
    let inner: ProgressStore
    let sync: ProgressSync
    public init(inner: ProgressStore, sync: ProgressSync) { self.inner = inner; self.sync = sync }

    public func load() async -> LearnerProgress { await inner.load() }

    @discardableResult
    public func update<T: Sendable>(_ change: @Sendable (inout LearnerProgress) -> T) async throws -> T {
        let result = try await inner.update(change)
        await sync.schedule()
        return result
    }
}
