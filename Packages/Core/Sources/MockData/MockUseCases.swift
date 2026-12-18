import Foundation
import Domain

/// Lưu cài đặt trong bộ nhớ — dùng cho Preview/test, không ghi vào máy
public final class InMemoryPreferencesRepository: PreferencesRepository, @unchecked Sendable {
    private let lock = NSLock()
    private var learning = LearningPreferences.default
    private var onboarded = false
    public init() {}

    public func learningPreferences() -> LearningPreferences { lock.withLock { learning } }
    public func saveLearningPreferences(_ preferences: LearningPreferences) { lock.withLock { learning = preferences } }
    public var hasOnboarded: Bool { lock.withLock { onboarded } }
    public func setOnboarded(_ value: Bool) { lock.withLock { onboarded = value } }
}

extension UseCases {
    /// Toàn bộ UseCase chạy trên dữ liệu mẫu — dùng cho Xcode Preview, test và chế độ chạy thử
    public static let mock: UseCases = {
        let repo = MockRepository()
        return UseCases(auth: repo, user: repo, learning: repo, vocabulary: repo, content: repo, ai: repo,
                        tutors: repo, billing: repo, preferences: InMemoryPreferencesRepository(),
                        purchases: MockPurchaseService(), reminders: MockReminderScheduler(), speech: MockSpeech(),
                        recognizer: MockSpeechRecognizer(text: "Hello, my name is Linh."))
    }()
}
