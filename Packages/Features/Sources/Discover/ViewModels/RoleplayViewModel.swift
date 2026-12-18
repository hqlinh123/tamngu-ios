import Foundation
import Observation
import PresentationKit

/// AI đóng vai (chủ quán ramen) — hội thoại tiếng Nhật
@MainActor @Observable
public final class RoleplayViewModel {
    /// Đoạn mở đầu cảnh "quán ramen" (sau này lấy từ kịch bản trên server)
    public static let defaultOpening: [ChatMessage] = [
        ChatMessage(role: .assistant, text: "いらっしゃいませ！ご注文は？", translation: "Xin mời! Quý khách gọi gì ạ?"),
        ChatMessage(role: .user, text: "ラーメンをひとつください。"),
        ChatMessage(role: .correction, text: "Rất tự nhiên! Lịch sự hơn: ラーメンを一つお願いします。"),
        ChatMessage(role: .assistant, text: "醤油と味噌、どちらがいいですか？", translation: "Vị shoyu hay miso ạ?"),
    ]
    public let suggestions = ["味噌でお願いします", "おすすめは？", "いくらですか？"]
    public var input = ""
    public private(set) var messages: [ChatMessage]
    public private(set) var sending = false

    private let sendMessage: SendRoleplayMessageUseCase
    public init(opening: [ChatMessage], sendMessage: SendRoleplayMessageUseCase) {
        self.messages = opening
        self.sendMessage = sendMessage
    }

    public func send(_ text: String) async -> AIChatResult {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !sending else { return .ignored }
        let history = messages + [ChatMessage(role: .user, text: text)]
        sending = true; defer { sending = false }
        do {
            let reply = try await sendMessage.execute(history: history, language: .japanese)
            messages = history + reply
            input = ""
            return .sent
        } catch DomainError.aiLimitReached {
            return .limitReached
        } catch {
            return .failed
        }
    }
}
