import Foundation
import Domain
import AVFoundation

// MARK: - Giọng đọc

public final class SystemSpeechService: SpeechService, @unchecked Sendable {
    private let synth = AVSpeechSynthesizer()
    public init() {}
    public func speak(_ text: String, language: Language, rate: Float) async {
        let u = AVSpeechUtterance(string: text)
        u.voice = AVSpeechSynthesisVoice(language: language.speechLocale)
        u.rate = AVSpeechUtteranceDefaultSpeechRate * rate
        synth.speak(u)
    }
}
