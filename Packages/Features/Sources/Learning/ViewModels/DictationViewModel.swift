import Foundation
import Observation
import PresentationKit

/// Nghe & chép: phát câu, người học gõ lại
@MainActor @Observable
public final class DictationViewModel {
    public let sentence = "Could you call a taxi for me?"
    public var text = "Could you call a taxi for"
    public private(set) var replays = 2
    public private(set) var isCorrect: Bool?

    private let speak: SpeakTextUseCase
    public init(speak: SpeakTextUseCase) { self.speak = speak }

    public func play(rate: Float = 1) async { await speak.execute(sentence, language: .english, rate: rate) }

    public func replay() async {
        guard replays > 0 else { return }
        replays -= 1
        await play()
    }

    /// So sánh không phân biệt hoa thường và dấu câu
    public func check() -> Bool {
        let normalize: (String) -> String = { $0.lowercased().filter { $0.isLetter || $0.isNumber || $0 == " " }
            .split(separator: " ").joined(separator: " ") }
        let ok = normalize(text) == normalize(sentence)
        isCorrect = ok
        return true   // mockup luôn cho đi tiếp; dùng isCorrect để hiện phản hồi
    }
}
