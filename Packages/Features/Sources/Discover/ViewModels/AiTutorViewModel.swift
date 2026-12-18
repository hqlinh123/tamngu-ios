import Foundation
import Observation
import PresentationKit

/// Gia sư AI: hỏi ngữ pháp/từ vựng bằng tiếng Việt, có thể kèm ảnh bài tập
@MainActor @Observable
public final class AiTutorViewModel {
    public let suggestions = ["Thêm ví dụ", "So với tiếng Nhật", "Tạo 5 câu luyện"]
    public var input = ""
    public private(set) var messages: [ChatMessage] = []
    public private(set) var sending = false
    public private(set) var errorMessage: String?
    /// Lỗi vì chưa đăng nhập → hiện nút Đăng nhập
    public private(set) var needsSignIn = false

    private let askTutor: AskAITutorUseCase
    public init(askTutor: AskAITutorUseCase) { self.askTutor = askTutor }

    public func ask(imageData: Data? = nil) async -> AIChatResult {
        let question = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty || imageData != nil, !sending else { return .ignored }
        sending = true; errorMessage = nil; needsSignIn = false; defer { sending = false }
        do {
            let answer = try await askTutor.execute(question: question, imageData: imageData)
            messages += [ChatMessage(role: .user, text: question), answer]
            input = ""
            return .sent
        } catch DomainError.signInRequired {
            needsSignIn = true
            errorMessage = ErrorMessage.from(DomainError.signInRequired)
            return .failed
        } catch DomainError.aiLimitReached {
            return .limitReached
        } catch {
            errorMessage = ErrorMessage.from(error)
            return .failed
        }
    }
}
