import Foundation

public protocol SpeechService: Sendable {
    func speak(_ text: String, language: Language, rate: Float) async
}
