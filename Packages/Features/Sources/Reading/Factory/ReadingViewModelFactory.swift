import Foundation
import PresentationKit

/// Tạo ViewModel của module này từ UseCases. App và Preview đều gọi qua đây.
@MainActor
extension UseCases {
    public func makeArticlesViewModel() -> ArticlesViewModel { .init(getArticles: getArticles) }
    public func makeReaderViewModel(id: String) -> ReaderViewModel {
        .init(articleID: id, getArticle: getArticle, searchWords: searchWords, saveWord: saveWord, speak: speakText)
    }
}
