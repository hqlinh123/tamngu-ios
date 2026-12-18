import Foundation
import Observation
import PresentationKit

/// Đọc báo tam ngữ: nội dung lấy từ bài do trang quản trị xuất bản
@MainActor @Observable
public final class ReaderViewModel {
    public enum Mode: String, CaseIterable { case original, bilingual, vietnamese }

    public let articleID: String
    public var mode: Mode = .bilingual
    public var showReading = true
    public var slow = false
    /// Từ đang tra (chạm vào một mảnh câu)
    public private(set) var selected: String?
    public private(set) var lookup: Word?
    public private(set) var saved = false
    public private(set) var playingIndex: Int?
    public private(set) var article: Article?
    public private(set) var state: ViewState = .idle

    private let getArticle: GetArticleUseCase
    private let searchWords: SearchWordsUseCase
    private let saveWord: SaveWordUseCase
    private let speak: SpeakTextUseCase
    private var playback: Task<Void, Never>?

    public init(articleID: String, getArticle: GetArticleUseCase, searchWords: SearchWordsUseCase,
         saveWord: SaveWordUseCase, speak: SpeakTextUseCase) {
        self.articleID = articleID; self.getArticle = getArticle; self.searchWords = searchWords
        self.saveWord = saveWord; self.speak = speak
    }

    public func load() async {
        state = .loading
        do { article = try await getArticle.execute(id: articleID); state = .loaded }
        catch { state = .failed(ErrorMessage.from(error)) }
    }

    public func label(for mode: Mode) -> String {
        switch mode {
        case .original:
            switch article?.language { case .english: return "English"; case .japanese: return "日本語"; case .chinese: return "中文"; case nil: return "Bản gốc" }
        case .bilingual: return "Song ngữ"
        case .vietnamese: return "Tiếng Việt"
        }
    }

    /// Mảnh để chạm tra từ: dùng tokens của câu; câu tiếng Anh chưa tách thì tách theo khoảng trắng
    public func tokens(_ s: Sentence) -> [String] {
        if !s.tokens.isEmpty { return s.tokens }
        return article?.language == .english ? s.text.split(separator: " ").map(String.init) : [s.text]
    }

    public func select(_ token: String) async {
        let clean = token.trimmingCharacters(in: .punctuationCharacters.union(.whitespaces).union(CharacterSet(charactersIn: "。、！？「」")))
        guard !clean.isEmpty else { return }
        selected = clean; saved = false
        lookup = try? await searchWords.execute(clean).first
    }

    public func closeLookup() { selected = nil; lookup = nil }

    public func saveSelectedWord() async {
        guard let lookup else { return }
        do { try await saveWord.execute(lookup); saved = true } catch {}
    }

    public func speakLookup() async {
        guard let lookup, let lang = article?.language else { return }
        await speak.execute(lookup.surface(in: lang), language: lang)
    }

    /// Đọc lần lượt từng đoạn; chạm lần nữa để dừng
    public func togglePlayback() {
        if playback != nil { playback?.cancel(); playback = nil; playingIndex = nil; return }
        guard let article else { return }
        let rate: Float = slow ? 0.6 : 0.9
        playback = Task { [weak self] in
            for (i, p) in article.paragraphs.enumerated() {
                guard !Task.isCancelled else { break }
                self?.playingIndex = i
                await self?.speak.execute(p.text, language: article.language, rate: rate)
            }
            self?.playingIndex = nil; self?.playback = nil
        }
    }

    public var progress: Double {
        guard let article, !article.paragraphs.isEmpty, let i = playingIndex else { return 0 }
        return Double(i + 1) / Double(article.paragraphs.count)
    }
}
