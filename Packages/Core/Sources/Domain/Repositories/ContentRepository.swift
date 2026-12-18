import Foundation

/// Tầng Domain chỉ khai báo "cần gì"; tầng Data hiện thực (API thật hoặc dữ liệu mẫu).
public protocol ContentRepository: Sendable {
    func articles(language: Language?) async throws -> [Article]
    func article(id: String) async throws -> Article
    func games() async throws -> [GameInfo]
    func dailyGames() async throws -> [DailyGame]
}
