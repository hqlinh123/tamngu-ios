import Foundation

/// Ghi nhận sự kiện học tập (ẩn danh theo thiết bị) để trang quản trị tính thống kê:
/// người học mỗi ngày, tỷ lệ giữ chân, phễu chuyển đổi, bài học hay bị bỏ dở.
public protocol EventReporter: Sendable {
    func track(_ name: AppEvent, lessonID: String?, props: [String: String]) async
}

public extension EventReporter {
    func track(_ name: AppEvent, lessonID: String? = nil) async { await track(name, lessonID: lessonID, props: [:]) }
}

/// Tên sự kiện khớp với backend (`EVENT_NAMES` trong backend/src/app-api)
public enum AppEvent: String, Codable, Sendable, CaseIterable {
    case appOpen = "app_open", signup, lessonStart = "lesson_start", lessonComplete = "lesson_complete",
         lessonAbandon = "lesson_abandon", purchase, reviewComplete = "review_complete", gamePlay = "game_play"
}

/// Không gửi gì — dùng cho test, Preview và chế độ dữ liệu mẫu
public struct NoopEventReporter: EventReporter {
    public init() {}
    public func track(_ name: AppEvent, lessonID: String?, props: [String: String]) async {}
}
