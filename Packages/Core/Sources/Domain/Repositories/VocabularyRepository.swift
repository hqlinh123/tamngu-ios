import Foundation

/// Tầng Domain chỉ khai báo "cần gì"; tầng Data hiện thực (API thật hoặc dữ liệu mẫu).
public protocol VocabularyRepository: Sendable {
    func wordOfTheDay() async throws -> Word
    func word(id: String) async throws -> Word
    func savedWords() async throws -> [Word]
    func dueCards() async throws -> [Word]
    func decks() async throws -> [Deck]
    func autoDecks() async throws -> [Deck]
    func generateDeck(topic: String) async throws -> Deck
    func search(_ query: String) async throws -> [Word]
    func save(_ word: Word) async throws
    func grade(_ word: Word, _ grade: ReviewGrade) async throws
}
