import Foundation

/// Tầng Domain chỉ khai báo "cần gì"; tầng Data hiện thực (API thật hoặc dữ liệu mẫu).
public protocol AIRepository: Sendable {
    /// Số lượt AI miễn phí còn lại hôm nay (nil = không giới hạn)
    func remainingFreeTurns() async -> Int?
    func roleplayReply(history: [ChatMessage], language: Language, scenario: String?) async throws -> [ChatMessage]
    func tutorAnswer(question: String, imageData: Data?) async throws -> ChatMessage
}
