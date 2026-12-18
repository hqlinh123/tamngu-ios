import Foundation

/// Tầng Domain chỉ khai báo "cần gì"; tầng Data hiện thực (API thật hoặc dữ liệu mẫu).
public protocol ContentRepository: Sendable {
    func articles(language: Language?) async throws -> [Article]
    func article(id: String) async throws -> Article
    func games() async throws -> [GameInfo]
    func dailyGames() async throws -> [DailyGame]
    /// Từ cho trò chơi: ưu tiên từ người học đã gặp, đủ cả 3 ngôn ngữ
    func gameWords(count: Int) async throws -> [Word]
    func trapPairs() async throws -> [TrapPair]
    /// Ghi kết quả một câu Cặp bẫy (sai thì vào sổ nhầm lẫn)
    func recordTrap(id: String, correct: Bool) async throws
    func mixups() async throws -> [MixupEntry]
    func offlineInfo() async throws -> OfflineContentInfo
    /// Chữ Hán có trong kho từ, kèm từ ghép
    func hanzi() async throws -> [HanziInfo]
}
