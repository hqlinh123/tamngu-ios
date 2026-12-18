import Foundation
import Domain

/// Hiện thực VocabularyRepository bằng API thật: gọi APIClient, nhận DTO, map sang entity Domain.
public struct RemoteVocabularyRepository: VocabularyRepository {
    public let api: APIClient

    public func wordOfTheDay() async throws -> Word { try await api.get(Endpoint.wordOfTheDay, as: WordDTO.self).toDomain() }
    public func word(id: String) async throws -> Word { try await api.get("vocabulary/\(id)", as: WordDTO.self).toDomain() }
    public func savedWords() async throws -> [Word] { try await api.get(Endpoint.savedWords, as: [WordDTO].self).map { $0.toDomain() } }
    public func dueCards() async throws -> [Word] { try await api.get(Endpoint.dueCards, as: [WordDTO].self).map { $0.toDomain() } }
    public func decks() async throws -> [Deck] { try await api.get(Endpoint.decks, as: [DeckDTO].self).map { $0.toDomain() } }
    public func autoDecks() async throws -> [Deck] { try await api.get(Endpoint.autoDecks, as: [DeckDTO].self).map { $0.toDomain() } }

    public func generateDeck(topic: String) async throws -> Deck {
        try await api.post(Endpoint.generateDeck, body: GenerateDeckRequestDTO(topic: topic), as: DeckDTO.self).toDomain()
    }

    public func search(_ query: String) async throws -> [Word] {
        guard !query.isEmpty else { return [] }
        return try await api.get(Endpoint.search, query: ["q": query], as: [WordDTO].self).map { $0.toDomain() }
    }

    public func save(_ word: Word) async throws {
        let _: EmptyDTO = try await api.post(Endpoint.save(word.id), body: EmptyDTO())
    }

    public func grade(_ word: Word, _ grade: ReviewGrade) async throws {
        let _: EmptyDTO = try await api.post(Endpoint.review(word.id), body: GradeRequestDTO(grade: String(describing: grade)))
    }
    public init(api: APIClient) { self.api = api }
}
