import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class SearchResultsViewModel {
    public var query: String
    public var filter = "Tất cả"
    public private(set) var results: [Word] = []
    public private(set) var state: ViewState = .idle

    private let searchWords: SearchWordsUseCase
    public init(query: String, searchWords: SearchWordsUseCase) {
        self.query = query.isEmpty ? "ga" : query
        self.searchWords = searchWords
    }

    /// Gọi lại mỗi khi query đổi; có debounce để không gọi API theo từng phím
    public func search() async {
        try? await Task.sleep(for: .milliseconds(250))
        guard !Task.isCancelled else { return }
        state = .loading
        do {
            results = try await searchWords.execute(query)
            state = results.isEmpty ? .empty : .loaded
        } catch {
            state = .failed(ErrorMessage.from(error))
        }
    }
}
