import Foundation
import PresentationKit

/// Tạo ViewModel của module này từ UseCases. App và Preview đều gọi qua đây.
@MainActor
extension UseCases {
    public func makeRoleplayViewModel() -> RoleplayViewModel { .init(sendMessage: sendRoleplayMessage, getProfile: getProfile) }
    public func makeAiTutorViewModel() -> AiTutorViewModel { .init(askTutor: askAITutor) }
    public func makeHanziMapViewModel() -> HanziMapViewModel { .init(getHanzi: getHanzi, speak: speakText) }
    public func makeHandwritingViewModel() -> HandwritingViewModel { .init() }
    public func makeExamPrepViewModel() -> ExamPrepViewModel { .init() }
}
