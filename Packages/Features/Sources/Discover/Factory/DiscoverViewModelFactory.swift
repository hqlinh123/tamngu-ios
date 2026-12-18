import Foundation
import PresentationKit

/// Tạo ViewModel của module này từ UseCases. App và Preview đều gọi qua đây.
@MainActor
extension UseCases {
    public func makeRoleplayViewModel() -> RoleplayViewModel { .init(opening: RoleplayViewModel.defaultOpening, sendMessage: sendRoleplayMessage) }
    public func makeAiTutorViewModel() -> AiTutorViewModel { .init(askTutor: askAITutor) }
    public func makeHanziMapViewModel() -> HanziMapViewModel { .init(speak: speakText) }
    public func makeHandwritingViewModel() -> HandwritingViewModel { .init() }
    public func makeExamPrepViewModel() -> ExamPrepViewModel { .init() }
}
