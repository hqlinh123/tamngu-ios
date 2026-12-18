import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class WordDetailViewModel {
    public let wordID: String
    public private(set) var word: Word = .placeholder
    public private(set) var saved = true
    public private(set) var state: ViewState = .idle

    private let getWord: GetWordDetailUseCase
    private let saveWord: SaveWordUseCase
    private let speakText: SpeakTextUseCase

    public init(wordID: String, getWord: GetWordDetailUseCase, saveWord: SaveWordUseCase, speak: SpeakTextUseCase) {
        self.wordID = wordID; self.getWord = getWord; self.saveWord = saveWord; self.speakText = speak
    }

    public func load() async {
        state = .loading
        do {
            word = try await getWord.execute(id: wordID)
            state = .loaded
        } catch {
            state = .failed(ErrorMessage.from(error))
        }
    }

    public func toggleSaved() async {
        saved.toggle()
        if saved { try? await saveWord.execute(word) }
    }

    public func speak(_ text: String, language: Language) async { await speakText.execute(text, language: language) }
}
