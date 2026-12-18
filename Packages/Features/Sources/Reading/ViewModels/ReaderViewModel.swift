import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class ReaderViewModel {
    public enum Mode: String, CaseIterable { case original = "日本語", bilingual = "Song ngữ", vietnamese = "Tiếng Việt" }

    public let articleID: String
    public var mode: Mode = .bilingual
    public var furigana = true
    public var selected: String? = "市場"
    public private(set) var playing = false
    public private(set) var article: Article?

    private let getArticle: GetArticleUseCase
    private let searchWords: SearchWordsUseCase
    private let saveWord: SaveWordUseCase
    private let speak: SpeakTextUseCase

    public init(articleID: String, getArticle: GetArticleUseCase, searchWords: SearchWordsUseCase,
         saveWord: SaveWordUseCase, speak: SpeakTextUseCase) {
        self.articleID = articleID; self.getArticle = getArticle; self.searchWords = searchWords
        self.saveWord = saveWord; self.speak = speak
    }

    public func load() async { article = try? await getArticle.execute(id: articleID) }

    /// Lưu từ đang chọn vào sổ từ (tra từ điển để lấy đủ 3 ngôn ngữ)
    public func saveSelectedWord() async {
        guard let selected, let word = try? await searchWords.execute(selected).first else { return }
        try? await saveWord.execute(word)
    }

    public func togglePlayback() async {
        playing.toggle()
        guard playing, let article else { return }
        await speak.execute(article.title, language: article.language)
        playing = false
    }
}
