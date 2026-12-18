import Foundation

/// Nơi lưu tiến độ của người học (file JSON trên máy, sau này đồng bộ lên server)
public protocol ProgressStore: Sendable {
    func load() async -> LearnerProgress
    /// Đọc – sửa – ghi trong một bước, tránh hai thao tác ghi đè lên nhau
    @discardableResult
    func update<T: Sendable>(_ change: @Sendable (inout LearnerProgress) -> T) async throws -> T
}

/// Nguồn nội dung khoá học (đóng gói trong app, sau này tải từ server)
public protocol ContentSource: Sendable {
    func content() async throws -> CourseContent
}

/// Lưu tiến độ trong bộ nhớ — dùng cho test và Preview
public actor InMemoryProgressStore: ProgressStore {
    private var progress: LearnerProgress
    public init(_ progress: LearnerProgress = LearnerProgress()) { self.progress = progress }
    public func load() async -> LearnerProgress { progress }
    @discardableResult
    public func update<T: Sendable>(_ change: @Sendable (inout LearnerProgress) -> T) async throws -> T { change(&progress) }
}
