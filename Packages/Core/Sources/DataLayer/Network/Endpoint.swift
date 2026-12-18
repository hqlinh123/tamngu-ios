import Foundation
import Domain

/// Đường dẫn API của backend Tam Ngữ (NestJS). Gom một chỗ để dễ đổi.
enum Endpoint {
    static let signIn = "auth/sign-in"
    static let signUp = "auth/sign-up"
    static let resetCode = "auth/reset-code"
    static let resetPassword = "auth/reset-password"
    static let wordOfTheDay = "vocabulary/word-of-the-day"
    static let savedWords = "vocabulary/saved"
    static let dueCards = "vocabulary/due"
    static let decks = "vocabulary/decks"
    static let autoDecks = "vocabulary/decks/auto"
    static let generateDeck = "vocabulary/decks/generate"
    static let search = "vocabulary/search"
    static func review(_ wordID: String) -> String { "vocabulary/\(wordID)/review" }
    static func save(_ wordID: String) -> String { "vocabulary/\(wordID)/save" }
}
