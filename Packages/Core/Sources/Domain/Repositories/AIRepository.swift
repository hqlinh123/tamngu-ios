import Foundation

/// Tầng Domain chỉ khai báo "cần gì"; tầng Data hiện thực (API thật hoặc dữ liệu mẫu).
public protocol AIRepository: Sendable {
    /// Số lượt AI miễn phí còn lại hôm nay (nil = không giới hạn)
    /// Số lượt AI miễn phí còn lại hôm nay; nil = không giới hạn (Premium).
    /// Ném `signInRequired` khi chưa đăng nhập, lỗi mạng khi không hỏi được máy chủ.
    func remainingFreeTurns() async throws -> Int?
    func roleplayReply(history: [ChatMessage], language: Language, scenario: String?) async throws -> [ChatMessage]
    func tutorAnswer(question: String, imageData: Data?) async throws -> ChatMessage
}
