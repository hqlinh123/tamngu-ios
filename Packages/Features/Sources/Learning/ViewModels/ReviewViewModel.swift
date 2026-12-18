import Foundation
import Observation
import PresentationKit

/// Ôn thẻ theo lặp lại ngắt quãng
@MainActor @Observable
public final class ReviewViewModel {
    public private(set) var cards: [Word] = []
    public private(set) var index = 0
    public private(set) var state: ViewState = .idle

    public var total: Int { cards.count }
    public var word: Word? { cards.indices.contains(index) ? cards[index] : nil }
    public var isFinished: Bool { state == .loaded && word == nil }
    public var newCount: Int { cards.filter { $0.mastery == .new }.count }
    public var learningCount: Int { cards.filter { $0.mastery == .learning }.count }
    public var masteredCount: Int { cards.filter { $0.mastery == .mastered }.count }

    private let getDueCards: GetDueCardsUseCase
    private let reviewCard: ReviewCardUseCase
    private let speak: SpeakTextUseCase

    public init(getDueCards: GetDueCardsUseCase, reviewCard: ReviewCardUseCase, speak: SpeakTextUseCase) {
        self.getDueCards = getDueCards; self.reviewCard = reviewCard; self.speak = speak
    }

    public func load() async {
        state = .loading
        do {
            cards = try await getDueCards.execute()
            index = 0
            state = cards.isEmpty ? .empty : .loaded
        } catch {
            state = .failed(ErrorMessage.from(error))
        }
    }

    public func grade(_ grade: ReviewGrade) async {
        guard let word else { return }
        try? await reviewCard.execute(word, grade: grade)
        index += 1
    }

    public func speakCurrent() async {
        guard let word else { return }
        await speak.execute(word.english, language: .english)
    }
}
