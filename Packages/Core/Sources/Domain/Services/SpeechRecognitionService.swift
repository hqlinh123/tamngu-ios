import Foundation

/// Ghi âm giọng người học và chuyển thành chữ (để chấm bài nói)
public protocol SpeechRecognitionService: Sendable {
    /// Xin quyền micro + nhận dạng giọng nói. Trả về false nếu người dùng từ chối.
    func requestAuthorization() async -> Bool
    /// Bắt đầu nghe; `onPartial` nhận văn bản tạm thời trong lúc nói
    func start(language: Language, onPartial: @escaping @Sendable (String) -> Void) async throws
    /// Dừng nghe và trả về văn bản cuối cùng
    func stop() async -> String
}

public enum SpeechRecognitionError: Error, Equatable {
    case notAuthorized
    case unavailable
    /// Không có micro dùng được (simulator không có micro, micro đang bị cuộc gọi / app khác giữ)
    case noMicrophone
}
