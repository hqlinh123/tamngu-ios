import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class VocabularyViewModel {
    public var query = ""
    public private(set) var wordOfDay: Word = .placeholder
    public private(set) var decks: [Deck] = []
    public private(set) var recent: [Word] = []
    public private(set) var state: ViewState = .idle

    private let getOverview: GetVocabularyOverviewUseCase
    private let speakText: SpeakTextUseCase
    public init(getOverview: GetVocabularyOverviewUseCase, speak: SpeakTextUseCase) {
        self.getOverview = getOverview; self.speakText = speak
    }

    public func load() async {
        if state != .loaded { state = .loading }
        do {
            let data = try await getOverview.execute()
            wordOfDay = data.wordOfTheDay; decks = data.decks; recent = data.recentWords
            state = .loaded
        } catch {
            state = .failed(ErrorMessage.from(error))
        }
    }

    public func speak(_ text: String, language: Language) async { await speakText.execute(text, language: language) }
}
