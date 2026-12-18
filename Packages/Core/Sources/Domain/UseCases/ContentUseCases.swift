import Foundation

public struct GetArticlesUseCase: Sendable {
    public let content: ContentRepository
    public func execute(language: Language?) async throws -> [Article] { try await content.articles(language: language) }
    public init(content: ContentRepository) { self.content = content }
}

public struct GetArticleUseCase: Sendable {
    public let content: ContentRepository
    public func execute(id: String) async throws -> Article { try await content.article(id: id) }
    public init(content: ContentRepository) { self.content = content }
}

public struct GetGamesUseCase: Sendable {
    public let content: ContentRepository
    public func execute() async throws -> [GameInfo] { try await content.games() }
    public init(content: ContentRepository) { self.content = content }
}

public struct GetDailyGamesUseCase: Sendable {
    public let content: ContentRepository
    public func execute() async throws -> [DailyGame] { try await content.dailyGames() }
    public init(content: ContentRepository) { self.content = content }
}

public struct GetGameWordsUseCase: Sendable {
    public let content: ContentRepository
    public func execute(count: Int) async throws -> [Word] { try await content.gameWords(count: count) }
    public func traps() async throws -> [TrapPair] { try await content.trapPairs() }
    public func record(trap id: String, correct: Bool) async { try? await content.recordTrap(id: id, correct: correct) }
    public func mixups() async throws -> [MixupEntry] { try await content.mixups() }
    public init(content: ContentRepository) { self.content = content }
}

public struct GetHanziUseCase: Sendable {
    public let content: ContentRepository
    public func execute() async throws -> [HanziInfo] { try await content.hanzi() }
    public init(content: ContentRepository) { self.content = content }
}

public struct GetOfflineInfoUseCase: Sendable {
    public let content: ContentRepository
    public func execute() async throws -> OfflineContentInfo { try await content.offlineInfo() }
    public init(content: ContentRepository) { self.content = content }
}
