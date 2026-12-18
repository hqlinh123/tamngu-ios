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
