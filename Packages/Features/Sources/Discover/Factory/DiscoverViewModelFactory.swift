import Foundation
import PresentationKit

/// Tạo ViewModel của module này từ UseCases. App và Preview đều gọi qua đây.
@MainActor
extension UseCases {
    public func makeRoleplayViewModel() -> RoleplayViewModel { .init(sendMessage: sendRoleplayMessage, getProfile: getProfile) }
    public func makeAiTutorViewModel() -> AiTutorViewModel { .init(askTutor: askAITutor) }
    public func makeMixupsViewModel() -> MixupsViewModel { .init(words: getGameWords) }
    public func makeToneCoachViewModel() -> ToneCoachViewModel { .init(words: getGameWords, speech: recognizeSpeech, speak: speakText) }
    public func makeHanziMapViewModel() -> HanziMapViewModel { .init(getHanzi: getHanzi, speak: speakText) }
    public func makeHandwritingViewModel() -> HandwritingViewModel { .init(recognize: recognizeHandwriting, search: searchWords, save: saveWord) }
    public func makeExamPrepViewModel() -> ExamPrepViewModel { .init() }
}
