import Foundation

/// Tầng Domain chỉ khai báo "cần gì"; tầng Data hiện thực (API thật hoặc dữ liệu mẫu).
public protocol UserRepository: Sendable {
    func profile() async throws -> UserProfile
    func languageProgress() async throws -> [LanguageProgress]
    func weeklyMinutes() async throws -> [Int]
    func badges() async throws -> [Badge]
    func leaderboard() async throws -> [LeaderboardEntry]
    func yearSummary() async throws -> YearSummary
}
