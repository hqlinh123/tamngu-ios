import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class LessonCompleteViewModel {
    public private(set) var result: LessonResult
    private let lessonID: String
    private let correct: Int
    private let total: Int
    private let completeLesson: CompleteLessonUseCase

    public init(lessonID: String = "u4-l3", correct: Int = 11, total: Int = 12, completeLesson: CompleteLessonUseCase) {
        self.lessonID = lessonID; self.correct = correct; self.total = total
        self.completeLesson = completeLesson
        result = LessonResult(xp: 0, accuracy: total == 0 ? 0 : Double(correct) / Double(total), newWords: 0, streak: 0)
    }

    public func load() async {
        if let r = try? await completeLesson.execute(lessonID: lessonID, correct: correct, total: total) { result = r }
    }
}
