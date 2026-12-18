import Foundation
import Observation
import PresentationKit

/// Kết quả cuối bài học (XP, độ chính xác, từ mới, chuỗi ngày)
@MainActor @Observable
public final class LessonCompleteViewModel {
    public let result: LessonResult
    public let title: String

    public init(result: LessonResult, title: String) {
        self.result = result; self.title = title
    }

    public var accuracyPercent: Int { Int((result.accuracy * 100).rounded()) }
    public var praise: String {
        switch result.accuracy {
        case 0.95...: "Hoàn hảo!"
        case 0.8..<0.95: "Hoàn thành bài học!"
        default: "Đã xong — ôn lại sẽ nhớ hơn!"
        }
    }
}
