import Foundation

public struct GetProfileUseCase: Sendable {
    public let user: UserRepository
    public func execute() async throws -> UserProfile { try await user.profile() }
    public init(user: UserRepository) { self.user = user }
}

/// Dữ liệu màn Tiến độ: thanh tiến độ từng ngôn ngữ + số phút 7 ngày
public struct LearningStats: Sendable {
    public var languages: [LanguageProgress]
    public var weeklyMinutes: [Int]
    public var totalMinutes: Int { weeklyMinutes.reduce(0, +) }
    public init(languages: [LanguageProgress], weeklyMinutes: [Int]) { self.languages = languages; self.weeklyMinutes = weeklyMinutes }
}

public struct GetLearningStatsUseCase: Sendable {
    public let user: UserRepository
    public func execute() async throws -> LearningStats {
        async let languages = user.languageProgress()
        async let minutes = user.weeklyMinutes()
        return try await LearningStats(languages: languages, weeklyMinutes: minutes)
    }
    public init(user: UserRepository) { self.user = user }
}

public struct GetBadgesUseCase: Sendable {
    public let user: UserRepository
    public func execute() async throws -> [Badge] { try await user.badges() }
    public init(user: UserRepository) { self.user = user }
}

public struct GetLeaderboardUseCase: Sendable {
    public let user: UserRepository
    public func execute() async throws -> [LeaderboardEntry] { try await user.leaderboard().sorted { $0.rank < $1.rank } }
    public init(user: UserRepository) { self.user = user }
}

public struct LearningPreferencesUseCase: Sendable {
    public let preferences: PreferencesRepository
    public func load() -> LearningPreferences { preferences.learningPreferences() }
    public func save(_ value: LearningPreferences) { preferences.saveLearningPreferences(value) }
    public init(preferences: PreferencesRepository) { self.preferences = preferences }
}

public struct GetYearSummaryUseCase: Sendable {
    public let user: UserRepository
    public func execute() async throws -> YearSummary { try await user.yearSummary() }
    public init(user: UserRepository) { self.user = user }
}
