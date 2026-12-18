import Foundation

/// Dữ liệu trang chủ gom từ nhiều repository
public struct HomeDashboard: Sendable {
    public var user: UserProfile
    public var currentLesson: Lesson
    public var dueReviewCount: Int
    /// Số phút học từng ngày tuần này, Thứ Hai → Chủ Nhật
    public var weekMinutes: [Int]
    public init(user: UserProfile, currentLesson: Lesson, dueReviewCount: Int, weekMinutes: [Int] = Array(repeating: 0, count: 7)) {
        self.user = user; self.currentLesson = currentLesson; self.dueReviewCount = dueReviewCount; self.weekMinutes = weekMinutes
    }
}

public struct GetHomeDashboardUseCase: Sendable {
    public let user: UserRepository
    public let learning: LearningRepository
    public let vocabulary: VocabularyRepository
    public func execute(language: Language) async throws -> HomeDashboard {
        async let profile = user.profile()
        async let lesson = learning.currentLesson(for: language)
        async let due = vocabulary.dueCards()
        async let week = user.weeklyMinutes()
        return try await HomeDashboard(user: profile, currentLesson: lesson, dueReviewCount: due.count, weekMinutes: week)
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
    /// - Parameter startedAt: lúc bắt đầu bài, để tính số phút học
    public func execute(session: LessonSession, correct: Int, startedAt: Date, now: Date = .now) async throws -> LessonResult {
        try await learning.complete(session: session, correct: correct, minutes: Self.minutes(session: session, startedAt: startedAt, now: now))
    }

    /// Số phút tính vào mục tiêu: thời gian thật, nhưng không quá thời lượng hợp lý của bài
    /// (để bài mở rồi bỏ đi làm việc khác không bị cộng cả tiếng đồng hồ). Tối thiểu 1 phút.
    public static func minutes(session: LessonSession, startedAt: Date, now: Date) -> Int {
        let elapsed = Int((now.timeIntervalSince(startedAt) / 60).rounded())
        let cap = max(session.lesson.minutes, session.exercises.count) + 2
        return min(max(1, elapsed), cap)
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

/// Cài đặt nhắc học: đọc, lưu (đồng bộ theo tài khoản), lập lại lịch thông báo từ tình hình học thật
public struct UpdateRemindersUseCase: Sendable {
    public let scheduler: ReminderScheduler
    public let repository: ReminderRepository
    public init(scheduler: ReminderScheduler, repository: ReminderRepository) { self.scheduler = scheduler; self.repository = repository }

    public func requestPermission() async -> Bool { await scheduler.requestPermission() }
    public func load() async -> [ReminderSetting] { ReminderSetting.normalized(await repository.reminderSettings()) }

    /// Lưu rồi đặt lại thông báo
    public func execute(_ settings: [ReminderSetting]) async {
        try? await repository.saveReminderSettings(settings)
        await refresh(settings)
    }

    /// Đặt lại thông báo (gọi khi mở / thoát app, sau khi học xong)
    public func refresh(_ settings: [ReminderSetting]? = nil) async {
        let s: [ReminderSetting]
        if let settings { s = settings } else { s = await load() }
        let plan = ReminderPlanner.plan(s, config: await repository.reminderConfig(), context: await repository.reminderContext())
        await scheduler.schedule(plan)
    }

    /// Nội dung thông báo giờ học chính sắp tới — cho thẻ xem trước
    public func preview(_ settings: [ReminderSetting]) async -> PlannedReminder? {
        var main = settings
        for i in main.indices where main[i].kind == .mainStudy { main[i].isOn = true; main[i].weekdays = Set(1...7) }
        main = main.filter { $0.kind == .mainStudy }
        var ctx = await repository.reminderContext()
        ctx.minutesToday = 0
        return ReminderPlanner.plan(main, config: await repository.reminderConfig(), context: ctx, days: 2, limit: 1).first
    }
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
