import Foundation
import PresentationKit

/// Tạo ViewModel của module này từ UseCases. App và Preview đều gọi qua đây.
@MainActor
extension UseCases {
    public func makeVocabularyViewModel() -> VocabularyViewModel { .init(getOverview: getVocabularyOverview, speak: speakText) }
    public func makeWordDetailViewModel(id: String) -> WordDetailViewModel {
        .init(wordID: id, getWord: getWordDetail, saveWord: saveWord, speak: speakText)
    }
    public func makeSearchResultsViewModel(query: String) -> SearchResultsViewModel { .init(query: query, searchWords: searchWords, getArticles: getArticles) }
    public func makeAutoDecksViewModel() -> AutoDecksViewModel { .init(getAutoDecks: getAutoDecks, generateDeck: generateDeck) }
}
