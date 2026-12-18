import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class ArticlesViewModel {
    /// nil = "Hợp trình độ" (mọi ngôn ngữ)
    public var filter: Language?
    public private(set) var articles: [Article] = []
    public private(set) var state: ViewState = .idle

    private let getArticles: GetArticlesUseCase
    public init(getArticles: GetArticlesUseCase) { self.getArticles = getArticles }

    public func load() async {
        state = .loading
        do {
            articles = try await getArticles.execute(language: filter)
            state = articles.isEmpty ? .empty : .loaded
        } catch {
            state = .failed(ErrorMessage.from(error))
        }
    }
}
