import Foundation

public struct VocabularyOverview: Sendable {
    public var wordOfTheDay: Word
    public var decks: [Deck]
    public var recentWords: [Word]
    public init(wordOfTheDay: Word, decks: [Deck], recentWords: [Word]) { self.wordOfTheDay = wordOfTheDay; self.decks = decks; self.recentWords = recentWords }
}

public struct GetVocabularyOverviewUseCase: Sendable {
    public let vocabulary: VocabularyRepository
    public func execute() async throws -> VocabularyOverview {
        async let word = vocabulary.wordOfTheDay()
        async let decks = vocabulary.decks()
        async let saved = vocabulary.savedWords()
        return try await VocabularyOverview(wordOfTheDay: word, decks: decks, recentWords: Array(saved.dropFirst(2).prefix(2)))
    }
    public init(vocabulary: VocabularyRepository) { self.vocabulary = vocabulary }
}

public struct GetWordDetailUseCase: Sendable {
    public let vocabulary: VocabularyRepository
    public func execute(id: String) async throws -> Word { try await vocabulary.word(id: id) }
    public init(vocabulary: VocabularyRepository) { self.vocabulary = vocabulary }
}

public struct SearchWordsUseCase: Sendable {
    public let vocabulary: VocabularyRepository
    public func execute(_ query: String) async throws -> [Word] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return [] }
        return try await vocabulary.search(q)
    }
    public init(vocabulary: VocabularyRepository) { self.vocabulary = vocabulary }
}

public struct SaveWordUseCase: Sendable {
    public let vocabulary: VocabularyRepository
    public func execute(_ word: Word) async throws { try await vocabulary.save(word) }
    public init(vocabulary: VocabularyRepository) { self.vocabulary = vocabulary }
}

public struct GetAutoDecksUseCase: Sendable {
    public let vocabulary: VocabularyRepository
    public func execute() async throws -> [Deck] { try await vocabulary.autoDecks() }
    public init(vocabulary: VocabularyRepository) { self.vocabulary = vocabulary }
}

public struct GenerateDeckUseCase: Sendable {
    public let vocabulary: VocabularyRepository
    public func execute(topic: String) async throws -> Deck {
        let t = topic.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { throw DomainError.emptyField("Chủ đề") }
        return try await vocabulary.generateDeck(topic: t)
    }
    public init(vocabulary: VocabularyRepository) { self.vocabulary = vocabulary }
}

public struct GetDueCardsUseCase: Sendable {
    public let vocabulary: VocabularyRepository
    public func execute() async throws -> [Word] { try await vocabulary.dueCards() }
    public init(vocabulary: VocabularyRepository) { self.vocabulary = vocabulary }
}

/// Chấm mức nhớ một thẻ (lặp lại ngắt quãng)
public struct ReviewCardUseCase: Sendable {
    public let vocabulary: VocabularyRepository
    public func execute(_ word: Word, grade: ReviewGrade) async throws { try await vocabulary.grade(word, grade) }
    public init(vocabulary: VocabularyRepository) { self.vocabulary = vocabulary }
}
