import Foundation
import PresentationKit

/// Tạo ViewModel của module này từ UseCases. App và Preview đều gọi qua đây.
@MainActor
extension UseCases {
    public func makeLessonViewModel() -> LessonViewModel { .init(speak: speakText) }
    public func makeWritingViewModel() -> WritingViewModel { .init() }
    public func makeLessonCompleteViewModel() -> LessonCompleteViewModel { .init(completeLesson: completeLesson) }
    public func makeReviewViewModel() -> ReviewViewModel { .init(getDueCards: getDueCards, reviewCard: reviewCard, speak: speakText) }
    public func makeSpeakingViewModel() -> SpeakingViewModel { .init(scorePronunciation: scorePronunciation, speak: speakText) }
    public func makeDictationViewModel() -> DictationViewModel { .init(speak: speakText) }
    public func makeSentenceBuildViewModel() -> SentenceBuildViewModel { .init() }
    public func makeFillBlankViewModel() -> FillBlankViewModel { .init() }
    public func makeShadowingViewModel() -> ShadowingViewModel { .init() }
}
