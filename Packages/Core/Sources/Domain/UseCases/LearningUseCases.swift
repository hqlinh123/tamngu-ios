import Foundation

/// Dữ liệu trang chủ gom từ nhiều repository
public struct HomeDashboard: Sendable {
    public var user: UserProfile
    public var currentLesson: Lesson
    public var dueReviewCount: Int
    public init(user: UserProfile, currentLesson: Lesson, dueReviewCount: Int) { self.user = user; self.currentLesson = currentLesson; self.dueReviewCount = dueReviewCount }
}

public struct GetHomeDashboardUseCase: Sendable {
    public let user: UserRepository
    public let learning: LearningRepository
    public let vocabulary: VocabularyRepository
    public func execute(language: Language) async throws -> HomeDashboard {
        async let profile = user.profile()
        async let lesson = learning.currentLesson(for: language)
        async let due = vocabulary.dueCards()
        return try await HomeDashboard(user: profile, currentLesson: lesson, dueReviewCount: due.count)
    }
    public init(user: UserRepository, learning: LearningRepository, vocabulary: VocabularyRepository) { self.user = user; self.learning = learning; self.vocabulary = vocabulary }
}

public struct GetCourseMapUseCase: Sendable {
    public let learning: LearningRepository
    public func execute(language: Language) async throws -> [Lesson] { try await learning.courseMap(for: language) }
    public init(learning: LearningRepository) { self.learning = learning }
}

public struct StartLessonUseCase: Sendable {
    public let learning: LearningRepository
    public init(learning: LearningRepository) { self.learning = learning }
    public func execute(lessonID: String) async throws -> LessonSession { try await learning.session(lessonID: lessonID) }
}

public struct FinishLessonUseCase: Sendable {
    public let learning: LearningRepository
    public init(learning: LearningRepository) { self.learning = learning }
    /// - Parameter startedAt: lúc bắt đầu bài, để tính số phút học (tối thiểu 1 phút)
    public func execute(session: LessonSession, correct: Int, startedAt: Date, now: Date = .now) async throws -> LessonResult {
        let minutes = max(1, Int((now.timeIntervalSince(startedAt) / 60).rounded()))
        return try await learning.complete(session: session, correct: correct, minutes: minutes)
    }
}

public struct CompleteLessonUseCase: Sendable {
    public let learning: LearningRepository
    public func execute(lessonID: String, correct: Int, total: Int) async throws -> LessonResult {
        try await learning.complete(lessonID: lessonID, accuracy: total == 0 ? 0 : Double(correct) / Double(total))
    }
    public init(learning: LearningRepository) { self.learning = learning }
}

/// Phát âm một từ/câu bằng giọng đọc hệ thống
public struct SpeakTextUseCase: Sendable {
    public let speech: SpeechService
    public func execute(_ text: String, language: Language, rate: Float = 0.9) async {
        await speech.speak(text, language: language, rate: rate)
    }
    public init(speech: SpeechService) { self.speech = speech }
}

public struct UpdateRemindersUseCase: Sendable {
    public let scheduler: ReminderScheduler
    public func requestPermission() async -> Bool { await scheduler.requestPermission() }
    public func execute(_ settings: [ReminderSetting]) async { await scheduler.apply(settings) }
    public init(scheduler: ReminderScheduler) { self.scheduler = scheduler }
}

/// Nghe người học nói và trả về văn bản nhận dạng được
public struct RecognizeSpeechUseCase: Sendable {
    public let recognizer: SpeechRecognitionService
    public init(recognizer: SpeechRecognitionService) { self.recognizer = recognizer }
    public func requestAuthorization() async -> Bool { await recognizer.requestAuthorization() }
    public func start(language: Language, onPartial: @escaping @Sendable (String) -> Void) async throws {
        try await recognizer.start(language: language, onPartial: onPartial)
    }
    public func stop() async -> String { await recognizer.stop() }
}

public struct PlacementTestUseCase: Sendable {
    public let learning: LearningRepository
    public let user: UserRepository
    public init(learning: LearningRepository, user: UserRepository) { self.learning = learning; self.user = user }
    public func language() async -> Language { (try? await user.profile().languages.first) ?? .english }
    public func levels(language: Language) async throws -> [PlacementLevel] { try await learning.placementQuestions(language: language) }
    public func apply(language: Language, unitIndex: Int) async throws { try await learning.applyPlacement(language: language, unitIndex: unitIndex) }
}
