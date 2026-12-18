import Foundation

/// Tầng Domain chỉ khai báo "cần gì"; tầng Data hiện thực (API thật hoặc dữ liệu mẫu).
public protocol LearningRepository: Sendable {
    func currentLesson(for language: Language) async throws -> Lesson
    func courseMap(for language: Language) async throws -> [Lesson]
    func complete(lessonID: String, accuracy: Double) async throws -> LessonResult
    /// Tạo phiên học (danh sách câu hỏi) cho một bài
    func session(lessonID: String) async throws -> LessonSession
    /// Lưu kết quả một phiên học: cập nhật XP, phút học, chuỗi ngày, thẻ ôn tập
    func complete(session: LessonSession, correct: Int, minutes: Int) async throws -> LessonResult
}
