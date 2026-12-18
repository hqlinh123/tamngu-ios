import Foundation

/// Tầng Domain chỉ khai báo "cần gì"; tầng Data hiện thực (API thật hoặc dữ liệu mẫu).
public protocol LearningRepository: Sendable {
    func currentLesson(for language: Language) async throws -> Lesson
    func courseMap(for language: Language) async throws -> [Lesson]
    func complete(lessonID: String, accuracy: Double) async throws -> LessonResult
}
