import Foundation
import PresentationKit

/// Tạo ViewModel của module này từ UseCases. App và Preview đều gọi qua đây.
@MainActor
extension UseCases {
    public func makeLessonViewModel(lessonID: String?) -> LessonViewModel {
        .init(lessonID: lessonID, startLesson: startLesson, finishLesson: finishLesson, getCourseMap: getCourseMap,
              preferences: learningPreferences, speak: speakText, recognize: recognizeSpeech)
    }
    public func makeWritingViewModel() -> WritingViewModel { .init() }
    /// Màn kết quả mở trực tiếp (không qua bài học) — hiện kết quả trống
    public func makeLessonCompleteViewModel() -> LessonCompleteViewModel {
        .init(result: LessonResult(xp: 0, accuracy: 0, newWords: 0, streak: 0), title: "")
    }
    public func makeReviewViewModel() -> ReviewViewModel { .init(getDueCards: getDueCards, reviewCard: reviewCard, speak: speakText) }
    public func makeSpeakingViewModel() -> SpeakingViewModel { .init(scorePronunciation: scorePronunciation, speak: speakText) }
    public func makeDictationViewModel() -> DictationViewModel { .init(speak: speakText) }
    public func makeSentenceBuildViewModel() -> SentenceBuildViewModel { .init() }
    public func makeFillBlankViewModel() -> FillBlankViewModel { .init() }
    public func makeShadowingViewModel() -> ShadowingViewModel { .init() }
}
