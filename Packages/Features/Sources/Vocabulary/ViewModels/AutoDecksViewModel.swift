import Foundation
import Observation
import PresentationKit

/// Bộ từ tự làm mới liên tục, không giới hạn
@MainActor @Observable
public final class AutoDecksViewModel {
    public enum Cadence: String, CaseIterable { case daily = "Hằng ngày", afterLesson = "Sau mỗi bài", weekly = "Hằng tuần" }
    public var cadence: Cadence = .daily
    public var topic = ""
    public private(set) var decks: [Deck] = []
    public private(set) var generating = false
    public private(set) var errorMessage: String?

    private let getAutoDecks: GetAutoDecksUseCase
    private let generateDeck: GenerateDeckUseCase
    public init(getAutoDecks: GetAutoDecksUseCase, generateDeck: GenerateDeckUseCase) {
        self.getAutoDecks = getAutoDecks; self.generateDeck = generateDeck
    }

    public func generate() async {
        generating = true; defer { generating = false }
        do {
            let deck = try await generateDeck.execute(topic: topic)
            decks.insert(deck, at: 0); topic = ""; errorMessage = nil
        } catch {
            errorMessage = ErrorMessage.from(error)
        }
    }

    public func refresh() async {
        guard let fresh = try? await getAutoDecks.execute() else { return }
        decks = fresh + decks.filter { $0.source == .ai }
    }
}
