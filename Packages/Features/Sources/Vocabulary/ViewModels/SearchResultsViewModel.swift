import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class SearchResultsViewModel {
    public var query: String
    public var filter = "Tất cả"
    public private(set) var results: [Word] = []
    /// Bài đọc có chứa từ vừa tìm (theo chữ của từ đầu tiên tìm được ở cả 3 ngôn ngữ)
    public private(set) var articleHits: [(article: Article, snippet: String)] = []
    public private(set) var state: ViewState = .idle

    private let searchWords: SearchWordsUseCase
    private let getArticles: GetArticlesUseCase
    public init(query: String, searchWords: SearchWordsUseCase, getArticles: GetArticlesUseCase) {
        self.query = query
        self.searchWords = searchWords; self.getArticles = getArticles
    }

    /// Gọi lại mỗi khi query đổi; có debounce để không gọi API theo từng phím
    public func search() async {
        try? await Task.sleep(for: .milliseconds(250))
        guard !Task.isCancelled else { return }
        state = .loading
        do {
            results = try await searchWords.execute(query)
            articleHits = await findArticles()
            state = results.isEmpty && articleHits.isEmpty ? .empty : .loaded
        } catch {
            state = .failed(ErrorMessage.from(error))
        }
    }

    private func findArticles() async -> [(article: Article, snippet: String)] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty, let all = try? await getArticles.execute(language: nil) else { return [] }
        let needles = [q] + (results.first.map { w in Language.allCases.map { w.surface(in: $0) } } ?? [])
        return all.compactMap { a in
            for p in a.paragraphs {
                if needles.contains(where: { !$0.isEmpty && p.text.localizedCaseInsensitiveContains($0) }) { return (a, p.text) }
                if p.vietnamese.localizedCaseInsensitiveContains(q) { return (a, p.vietnamese) }
            }
            return nil
        }.prefix(5).map { $0 }
    }
}
